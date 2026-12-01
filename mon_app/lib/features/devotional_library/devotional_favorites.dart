import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../onboarding/presentation/providers/onboarding_providers.dart';

final devotionalFavoritesProvider =
    NotifierProvider<DevotionalFavorites, Set<String>>(DevotionalFavorites.new);

class DevotionalFavorites extends Notifier<Set<String>> {
  static const _storageKey = 'devotional_favorites';

  @override
  Set<String> build() {
    final values = ref
        .watch(sharedPreferencesProvider)
        .getStringList(_storageKey);
    return {...?values};
  }

  bool contains(String key) => state.contains(key);

  Future<void> toggle(String key) async {
    final next = {...state};
    next.contains(key) ? next.remove(key) : next.add(key);
    state = next;
    try {
      await ref
          .read(sharedPreferencesProvider)
          .setStringList(_storageKey, next.toList());
    } catch (_) {
      // Le favori reste utilisable pendant la session si le stockage echoue.
    }
  }
}

String verseFavoriteKey(String id) => 'verse:$id';
String meditationFavoriteKey(String id) => 'meditation:$id';
