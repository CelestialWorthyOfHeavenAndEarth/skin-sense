import 'dart:io';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';
import '../core/constants.dart';
import '../models/scan_result.dart';
import '../services/database_helper.dart';
import '../services/image_utils.dart';

class ResultScreen extends StatefulWidget {
  final String imagePath;
  final ModelType modelType;
  final Map<String, double> probabilities;

  const ResultScreen({
    super.key,
    required this.imagePath,
    required this.modelType,
    required this.probabilities,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  String? _selectedLocation;
  bool _isSaved = false;

  late MapEntry<String, double> _topPrediction;
  late RiskLevel _riskLevel;
  late List<MapEntry<String, double>> _top3Normalized;
  late double _topNormalizedPct;

  @override
  void initState() {
    super.initState();
    _topPrediction = ImageUtils.getTopPrediction(widget.probabilities);

    if (widget.modelType == ModelType.lesion) {
      _riskLevel = getLesionRisk(_topPrediction.key);
    } else if (widget.modelType == ModelType.acne) {
      _riskLevel = getAcneRisk(_topPrediction.key);
    } else {
      _riskLevel = RiskLevel.lowRisk;
    }

    // Compute normalized top-3
    final sorted = widget.probabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final top3slice = sorted.take(3).toList();
    final total = top3slice.fold(0.0, (sum, e) => sum + e.value);
    if (total > 0) {
      _top3Normalized = top3slice
          .map((e) => MapEntry(e.key, e.value / total * 100))
          .toList();
    } else {
      _top3Normalized = top3slice
          .map((e) => MapEntry(e.key, 100.0 / top3slice.length))
          .toList();
    }
    _topNormalizedPct = _top3Normalized.isNotEmpty ? _top3Normalized[0].value : 0;
  }

  Future<void> _saveScan() async {
    if (_selectedLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a body location')),
      );
      return;
    }

    final scan = ScanResult(
      modelType: widget.modelType,
      imagePath: widget.imagePath,
      predictedClass: _topPrediction.key,
      confidence: _topPrediction.value,
      allProbabilities: widget.probabilities,
      bodyLocation: _selectedLocation!,
      riskLevel: _riskLevel,
      timestamp: DateTime.now(),
    );

    final db = DatabaseHelper();
    await db.insertScan(scan);

    // Longitudinal change alert for lesion model
    if (widget.modelType == ModelType.lesion) {
      await _checkEscalation(scan);
    }

    setState(() => _isSaved = true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Scan saved to history'),
          backgroundColor: Theme.of(context).colorScheme.primary,
        ),
      );
    }
  }

  Future<void> _checkEscalation(ScanResult currentScan) async {
    final db = DatabaseHelper();
    final previousScans = await db.getScansForLocation(
      currentScan.bodyLocation,
      currentScan.modelType,
    );

    if (previousScans.length < 2) return;
    final previousScan = previousScans[1];

    final riskOrder = {
      RiskLevel.lowRisk: 0,
      RiskLevel.clear: 0,
      RiskLevel.mild: 1,
      RiskLevel.mediumRisk: 2,
      RiskLevel.moderate: 2,
      RiskLevel.severe: 4,
      RiskLevel.highRisk: 5,
    };

    final currentRiskVal = riskOrder[currentScan.riskLevel] ?? 0;
    final previousRiskVal = riskOrder[previousScan.riskLevel] ?? 0;

    if (currentRiskVal > previousRiskVal && mounted) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded,
                  color: Theme.of(context).colorScheme.error),
              const SizedBox(width: 8),
              const Text('Risk Escalation'),
            ],
          ),
          content: Text(
            'The risk level at "${currentScan.bodyLocation}" has increased '
            'from ${getRiskLabel(previousScan.riskLevel)} to '
            '${getRiskLabel(currentScan.riskLevel)} since your last scan '
            'on ${DateFormat.yMMMd().format(previousScan.timestamp)}.\n\n'
            'Consider consulting a dermatologist for evaluation.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _openDermatologist() async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/dermatologist+near+me',
    );
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showReferral = widget.modelType == ModelType.lesion &&
        _riskLevel == RiskLevel.highRisk;

    return Scaffold(
      appBar: AppBar(title: const Text('Results')),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image preview
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Image.file(
                    File(widget.imagePath),
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Top prediction + risk badge
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          getDisplayName(widget.modelType, _topPrediction.key),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Most likely diagnosis',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.grey[500],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          confidenceLabel(_topNormalizedPct),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: confidenceLabelColor(_topNormalizedPct),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.modelType != ModelType.skintone)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: getRiskColor(_riskLevel).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: getRiskColor(_riskLevel).withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        getRiskLabel(_riskLevel),
                        style: TextStyle(
                          color: getRiskColor(_riskLevel),
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),

              // Description
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2C),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF2A2A3C)),
                ),
                child: Text(
                  getDescription(widget.modelType, _topPrediction.key),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.grey[300],
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Differential Diagnosis — top 3 bars
              Text(
                'Differential Diagnosis',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              ..._buildTop3Bars(theme),
              const SizedBox(height: 24),

              // Referral button for high-risk lesions
              if (showReferral) ...[
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _openDermatologist,
                    icon: const Icon(Icons.local_hospital),
                    label: const Text('Find a Dermatologist'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.error,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Body location picker + save
              const Divider(height: 1, color: Color(0xFF2A2A3C)),
              const SizedBox(height: 16),
              Text(
                'Save to History',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _selectedLocation,
                decoration: InputDecoration(
                  labelText: 'Body Location',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2A2A3C)),
                  ),
                  filled: true,
                  fillColor: const Color(0xFF1E1E2C),
                ),
                dropdownColor: const Color(0xFF1E1E2C),
                items: bodyLocations
                    .map((loc) => DropdownMenuItem(
                          value: loc,
                          child: Text(loc),
                        ))
                    .toList(),
                onChanged: _isSaved
                    ? null
                    : (val) => setState(() => _selectedLocation = val),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isSaved ? null : _saveScan,
                  icon: Icon(_isSaved ? Icons.check : Icons.save),
                  label: Text(_isSaved ? 'Saved' : 'Save Scan'),
                ),
              ),
              const SizedBox(height: 20),

              // Disclaimer
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    resultDisclaimer,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: Colors.grey[600],
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the top-3 differential diagnosis horizontal bars.
  List<Widget> _buildTop3Bars(ThemeData theme) {
    const barColors = [
      Color(0xFFEF5350), // 1st — red
      Color(0xFFFF9800), // 2nd — orange
      Color(0xFF616161), // 3rd — gray
    ];

    return _top3Normalized.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final displayName = getDisplayName(widget.modelType, item.key);
      final pct = item.value;
      final color = barColors[idx.clamp(0, barColors.length - 1)];

      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    displayName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: idx == 0 ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
                Text(
                  '${pct.toStringAsFixed(1)}%',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (pct / 100).clamp(0.0, 1.0),
                minHeight: 8,
                backgroundColor: const Color(0xFF2A2A3C),
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ],
        ),
      );
    }).toList();
  }
}
