/// Physical wiring order of the strip's colour channels. Many cheap controllers
/// ship with G/B swapped etc.; the user corrects it per device in settings.
enum RgbPinOrder {
  rgb,
  grb,
  brg,
  rbg,
  gbr,
  bgr;

  String get label => name.toUpperCase();

  /// Reorders logical (r, g, b) into the byte order the controller expects.
  ///
  /// Each letter in [label] names which logical channel is sent in that slot,
  /// e.g. GRB sends `[g, r, b]`.
  List<int> remap(int r, int g, int b) {
    final channels = {'R': r, 'G': g, 'B': b};
    return [for (final c in label.split('')) channels[c]!];
  }

  static RgbPinOrder fromName(String? name) =>
      RgbPinOrder.values.firstWhere((e) => e.name == name, orElse: () => RgbPinOrder.rgb);
}
