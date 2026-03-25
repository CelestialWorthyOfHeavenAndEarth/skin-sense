import '../core/constants.dart';

class ScanResult {
  final int? id;
  final ModelType modelType;
  final String imagePath;
  final String predictedClass;
  final double confidence;
  final Map<String, double> allProbabilities;
  final String bodyLocation;
  final RiskLevel riskLevel;
  final DateTime timestamp;

  ScanResult({
    this.id,
    required this.modelType,
    required this.imagePath,
    required this.predictedClass,
    required this.confidence,
    required this.allProbabilities,
    required this.bodyLocation,
    required this.riskLevel,
    required this.timestamp,
  });

  Map<String, dynamic> toMap() {
    return {
      'modelType': modelType.index,
      'imagePath': imagePath,
      'predictedClass': predictedClass,
      'confidence': confidence,
      'probabilities': allProbabilities.entries
          .map((e) => '${e.key}:${e.value}')
          .join(','),
      'bodyLocation': bodyLocation,
      'riskLevel': riskLevel.index,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ScanResult.fromMap(Map<String, dynamic> map) {
    final probMap = <String, double>{};
    final probStr = map['probabilities'] as String;
    if (probStr.isNotEmpty) {
      for (final entry in probStr.split(',')) {
        final parts = entry.split(':');
        if (parts.length == 2) {
          probMap[parts[0]] = double.tryParse(parts[1]) ?? 0.0;
        }
      }
    }

    return ScanResult(
      id: map['id'] as int?,
      modelType: ModelType.values[map['modelType'] as int],
      imagePath: map['imagePath'] as String,
      predictedClass: map['predictedClass'] as String,
      confidence: (map['confidence'] as num).toDouble(),
      allProbabilities: probMap,
      bodyLocation: map['bodyLocation'] as String,
      riskLevel: RiskLevel.values[map['riskLevel'] as int],
      timestamp: DateTime.parse(map['timestamp'] as String),
    );
  }
}
