import 'package:flutter/material.dart';

// ─── Model Types ───
enum ModelType { lesion, acne, skintone }

// ─── Asset Paths ───
const Map<ModelType, String> modelAssetPaths = {
  ModelType.lesion: 'assets/lesion_model.tflite',
  ModelType.acne: 'assets/acne_model.tflite',
  ModelType.skintone: 'assets/skintone_model.tflite',
};

// ─── Class Labels (model output order) ───
const Map<ModelType, List<String>> classLabels = {
  ModelType.lesion: ['akiec', 'bcc', 'bkl', 'df', 'mel', 'nv', 'vasc'],
  ModelType.acne: ['Clear', 'Mild', 'Moderate', 'Severe'],
  ModelType.skintone: [
    'Type I',
    'Type II',
    'Type III',
    'Type IV',
    'Type V',
    'Type VI',
  ],
};

// ─── Full Display Names ───
const Map<String, String> lesionDisplayNames = {
  'mel': 'Melanoma',
  'nv': 'Melanocytic Nevi',
  'bcc': 'Basal Cell Carcinoma',
  'akiec': 'Actinic Keratosis',
  'bkl': 'Benign Keratosis',
  'df': 'Dermatofibroma',
  'vasc': 'Vascular Lesions',
};

const Map<String, String> acneDisplayNames = {
  'Clear': 'Clear Skin',
  'Mild': 'Mild Acne',
  'Moderate': 'Moderate Acne',
  'Severe': 'Severe Acne',
};

const Map<String, String> skintoneDisplayNames = {
  'Type I': 'Fitzpatrick Type I',
  'Type II': 'Fitzpatrick Type II',
  'Type III': 'Fitzpatrick Type III',
  'Type IV': 'Fitzpatrick Type IV',
  'Type V': 'Fitzpatrick Type V',
  'Type VI': 'Fitzpatrick Type VI',
};

String getDisplayName(ModelType model, String className) {
  switch (model) {
    case ModelType.lesion:
      return lesionDisplayNames[className] ?? className;
    case ModelType.acne:
      return acneDisplayNames[className] ?? className;
    case ModelType.skintone:
      return skintoneDisplayNames[className] ?? className;
  }
}

// ─── Risk Levels ───
enum RiskLevel { lowRisk, mediumRisk, highRisk, clear, mild, moderate, severe }

// Lesion risk: 3-tier
const List<String> highRiskLesions = ['mel', 'bcc', 'akiec'];
const List<String> mediumRiskLesions = ['bkl', 'df'];
const List<String> lowRiskLesions = ['nv', 'vasc'];

RiskLevel getLesionRisk(String className) {
  if (highRiskLesions.contains(className)) return RiskLevel.highRisk;
  if (mediumRiskLesions.contains(className)) return RiskLevel.mediumRisk;
  return RiskLevel.lowRisk;
}

RiskLevel getAcneRisk(String className) {
  switch (className) {
    case 'Clear':
      return RiskLevel.clear;
    case 'Mild':
      return RiskLevel.mild;
    case 'Moderate':
      return RiskLevel.moderate;
    case 'Severe':
      return RiskLevel.severe;
    default:
      return RiskLevel.clear;
  }
}

Color getRiskColor(RiskLevel risk) {
  switch (risk) {
    case RiskLevel.highRisk:
    case RiskLevel.severe:
      return const Color(0xFFEF5350);
    case RiskLevel.mediumRisk:
    case RiskLevel.moderate:
      return const Color(0xFFFF9800);
    case RiskLevel.mild:
      return const Color(0xFFFFEB3B);
    case RiskLevel.lowRisk:
    case RiskLevel.clear:
      return const Color(0xFF66BB6A);
  }
}

String getRiskLabel(RiskLevel risk) {
  switch (risk) {
    case RiskLevel.highRisk:
      return 'High Risk';
    case RiskLevel.mediumRisk:
      return 'Medium Risk';
    case RiskLevel.lowRisk:
      return 'Low Risk';
    case RiskLevel.severe:
      return 'Severe';
    case RiskLevel.moderate:
      return 'Moderate';
    case RiskLevel.mild:
      return 'Mild';
    case RiskLevel.clear:
      return 'Clear';
  }
}

// ─── Confidence Label ───
String confidenceLabel(double normalizedTopPct) {
  if (normalizedTopPct >= 50) return 'High confidence';
  if (normalizedTopPct >= 35) return 'Moderate confidence';
  return 'Low confidence';
}

Color confidenceLabelColor(double normalizedTopPct) {
  if (normalizedTopPct >= 50) return const Color(0xFF66BB6A);
  if (normalizedTopPct >= 35) return const Color(0xFFFF9800);
  return const Color(0xFFEF5350);
}

// ─── Condition Descriptions ───
const Map<String, String> lesionDescriptions = {
  'akiec':
      'Actinic Keratosis / Intraepithelial Carcinoma — a pre-cancerous scaly patch caused by sun damage. Should be evaluated by a dermatologist.',
  'bcc':
      'Basal Cell Carcinoma — the most common form of skin cancer. Rarely metastasizes but can cause local tissue damage. Professional evaluation recommended.',
  'bkl':
      'Benign Keratosis — a non-cancerous skin growth such as seborrheic keratosis, solar lentigo, or lichen planus. Generally harmless.',
  'df':
      'Dermatofibroma — a common benign skin nodule, usually found on the legs. Typically requires no treatment.',
  'mel':
      'Melanoma — the most dangerous form of skin cancer. Can spread rapidly. Immediate dermatological evaluation strongly recommended.',
  'nv':
      'Melanocytic Nevus (Mole) — a common benign growth. Monitor for changes in size, shape, or color (ABCDE rules).',
  'vasc':
      'Vascular Lesion — includes angiomas, angiokeratomas, and pyogenic granulomas. Usually benign but may bleed.',
};

const Map<String, String> acneDescriptions = {
  'Clear': 'No significant acne detected. Your skin appears clear.',
  'Mild':
      'Mild acne — a few comedones (blackheads/whiteheads) and small pimples. Usually responds to over-the-counter treatments.',
  'Moderate':
      'Moderate acne — more widespread papules and pustules. Consider consulting a dermatologist for a treatment plan.',
  'Severe':
      'Severe acne — deep cysts, nodules, and widespread inflammation. Professional dermatological care strongly recommended.',
};

const Map<String, String> skintoneDescriptions = {
  'Type I':
      'Fitzpatrick Type I — Very fair skin, always burns, never tans. Highest sun sensitivity. SPF 50+ recommended.',
  'Type II':
      'Fitzpatrick Type II — Fair skin, burns easily, tans minimally. High sun sensitivity. SPF 30-50 recommended.',
  'Type III':
      'Fitzpatrick Type III — Medium skin, may burn, tans gradually. Moderate sun sensitivity.',
  'Type IV':
      'Fitzpatrick Type IV — Olive skin, rarely burns, tans easily. Lower sun sensitivity.',
  'Type V':
      'Fitzpatrick Type V — Brown skin, very rarely burns, tans very easily. Low sun sensitivity.',
  'Type VI':
      'Fitzpatrick Type VI — Deeply pigmented dark brown to black skin. Minimal sun sensitivity but still needs protection.',
};

String getDescription(ModelType model, String className) {
  switch (model) {
    case ModelType.lesion:
      return lesionDescriptions[className] ?? '';
    case ModelType.acne:
      return acneDescriptions[className] ?? '';
    case ModelType.skintone:
      return skintoneDescriptions[className] ?? '';
  }
}

// ─── Body Locations ───
const List<String> bodyLocations = [
  'Face', 'Scalp', 'Neck', 'Chest', 'Back', 'Abdomen',
  'Left Arm', 'Right Arm', 'Left Hand', 'Right Hand',
  'Left Leg', 'Right Leg', 'Left Foot', 'Right Foot', 'Other',
];

// ─── Model Display Info ───
const Map<ModelType, String> modelTitles = {
  ModelType.lesion: 'Skin Lesion Scanner',
  ModelType.acne: 'Acne Grader',
  ModelType.skintone: 'Skin Tone Classifier',
};

const Map<ModelType, String> modelSubtitles = {
  ModelType.lesion: '7-class dermoscopy lesion classifier',
  ModelType.acne: '4-level acne severity grading',
  ModelType.skintone: 'Fitzpatrick skin type detection',
};

const Map<ModelType, IconData> modelIcons = {
  ModelType.lesion: Icons.search,
  ModelType.acne: Icons.face_retouching_natural,
  ModelType.skintone: Icons.palette,
};

// ─── Disclaimer text ───
const String resultDisclaimer =
    'For informational purposes only. Not a substitute for medical diagnosis.';
