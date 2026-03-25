class ImageUtils {
  /// Returns the top predicted class and its confidence from a probability map.
  static MapEntry<String, double> getTopPrediction(
    Map<String, double> probabilities,
  ) {
    final sorted = probabilities.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return sorted.first;
  }
}
