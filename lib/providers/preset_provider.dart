import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show Color;

import '../models/light_preset.dart';
import 'ble_providers.dart';

class PresetsNotifier extends Notifier<List<LightPreset>> {
  @override
  List<LightPreset> build() => ref.watch(localStorageProvider).loadPresets() ?? kDefaultPresets;

  void save(LightPreset preset) {
    state = [for (final p in state) p.id == preset.id ? preset : p];
    ref.read(localStorageProvider).savePresets(state);
  }

  void resetDefaults() {
    state = kDefaultPresets;
    ref.read(localStorageProvider).savePresets(state);
  }
}

final presetsProvider = NotifierProvider<PresetsNotifier, List<LightPreset>>(PresetsNotifier.new);

/// The 8 colour swatches on the Color tab (shared across devices).
class FavoritesNotifier extends Notifier<List<Color>> {
  @override
  List<Color> build() {
    final saved = ref.watch(localStorageProvider).loadFavorites();
    return (saved != null && saved.length == kDefaultFavorites.length) ? saved : kDefaultFavorites;
  }

  void setAt(int index, Color color) {
    state = [for (var i = 0; i < state.length; i++) i == index ? color : state[i]];
    ref.read(localStorageProvider).saveFavorites(state);
  }
}

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<Color>>(FavoritesNotifier.new);
