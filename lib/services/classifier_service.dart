import 'dart:io';
import 'dart:typed_data';
import 'dart:math';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tflite_flutter/tflite_flutter.dart';
import 'package:image/image.dart' as img;
import '../core/constants.dart';

class ClassifierService {
  static final ClassifierService _instance = ClassifierService._internal();
  factory ClassifierService() => _instance;
  ClassifierService._internal();

  /// Copies model from assets to app documents directory.
  /// Always re-copies if file size doesn't match (handles model updates).
  Future<String> _getModelPath(ModelType modelType) async {
    final dir = await getApplicationDocumentsDirectory();
    final assetPath = modelAssetPaths[modelType]!;
    final fileName = assetPath.split('/').last;
    final file = File('${dir.path}/$fileName');

    // Load asset bytes
    final data = await rootBundle.load(assetPath);
    final assetBytes = data.buffer.asUint8List();

    // Re-copy if file doesn't exist OR size changed (model was updated)
    bool needsCopy = !await file.exists();
    if (!needsCopy) {
      final existingSize = await file.length();
      if (existingSize != assetBytes.length) {
        debugPrint('[$fileName] Size mismatch: cached=$existingSize, asset=${assetBytes.length}. Re-copying.');
        needsCopy = true;
      }
    }

    if (needsCopy) {
      await file.writeAsBytes(assetBytes, flush: true);
      debugPrint('[$fileName] Copied ${assetBytes.length} bytes → ${file.path}');
    } else {
      debugPrint('[$fileName] Using cached copy (${await file.length()} bytes)');
    }

    return file.path;
  }

  /// Main entry: preprocess image → run model → return probabilities.
  Future<Map<String, double>> classify(
    File imageFile,
    ModelType modelType,
  ) async {
    final modelPath = await _getModelPath(modelType);
    final imageBytes = await imageFile.readAsBytes();
    final labels = classLabels[modelType]!;

    // Preprocess
    final inputData = _preprocessImage(imageBytes);

    // Run inference
    final rawOutput = _runModel(modelPath, inputData);

    debugPrint('=== INFERENCE: ${modelType.name} ===');
    debugPrint('Raw output (${rawOutput.length} values): $rawOutput');

    // Apply softmax to convert logits → probabilities
    final probabilities = _softmax(rawOutput);
    debugPrint('Softmax: $probabilities');

    // Map to labels
    final Map<String, double> results = {};
    for (int i = 0; i < labels.length && i < probabilities.length; i++) {
      results[labels[i]] = probabilities[i];
    }
    debugPrint('Results: $results');

    return results;
  }

  /// Decode → resize 224×224 → normalize (pixel / 127.5) - 1.0
  static Float32List _preprocessImage(Uint8List imageBytes) {
    final image = img.decodeImage(imageBytes);
    if (image == null) throw Exception('Failed to decode image');
    final resized = img.copyResize(image, width: 224, height: 224);

    final input = Float32List(1 * 224 * 224 * 3);
    int idx = 0;
    for (int y = 0; y < 224; y++) {
      for (int x = 0; x < 224; x++) {
        final pixel = resized.getPixel(x, y);
        input[idx++] = (pixel.r.toDouble() / 127.5) - 1.0;
        input[idx++] = (pixel.g.toDouble() / 127.5) - 1.0;
        input[idx++] = (pixel.b.toDouble() / 127.5) - 1.0;
      }
    }
    return input;
  }

  /// Runs TFLite model, returns raw output as flat list of doubles.
  static List<double> _runModel(String modelPath, Float32List inputData) {
    final interpreter = Interpreter.fromFile(File(modelPath));

    final inTensor = interpreter.getInputTensor(0);
    final outTensor = interpreter.getOutputTensor(0);
    debugPrint('Input: shape=${inTensor.shape}, type=${inTensor.type}');
    debugPrint('Output: shape=${outTensor.shape}, type=${outTensor.type}');

    final outputShape = outTensor.shape;

    // Total output elements (handles any shape like [1,7] or [1,1,7])
    int totalElements = 1;
    for (final dim in outputShape) {
      totalElements *= dim;
    }

    // Allocate output — use the canonical List<List<double>> format
    // Assume shape is [1, N] (batch=1)
    final numClasses = totalElements ~/ outputShape[0];
    final output = List.generate(
      outputShape[0],
      (_) => List.filled(numClasses, 0.0),
    );

    final inputShaped = inputData.reshape([1, 224, 224, 3]);
    interpreter.run(inputShaped, output);
    interpreter.close();

    // Flatten
    final List<double> flat = [];
    for (final row in output) {
      flat.addAll(row);
    }
    return flat;
  }

  /// Softmax: logits → probabilities [0,1] summing to 1.0
  static List<double> _softmax(List<double> logits) {
    if (logits.every((v) => v == 0.0)) {
      debugPrint('⚠ WARNING: All logits are zero — model produced no output');
      return List.filled(logits.length, 1.0 / logits.length);
    }
    final maxVal = logits.reduce(max);
    final exps = logits.map((l) => exp(l - maxVal)).toList();
    final sumExps = exps.reduce((a, b) => a + b);
    return exps.map((e) => e / sumExps).toList();
  }
}
