import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ice_rolls/state.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<ProviderContainer> _container({Locale device = const Locale('pl')}) async {
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [preferencesProvider.overrideWithValue(prefs), deviceLocaleProvider.overrideWithValue(device)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('pierwszy start bierze język telefonu', () async {
    expect((await _container(device: const Locale('pl', 'PL'))).read(localeProvider), const Locale('pl'));
    expect((await _container(device: const Locale('en', 'GB'))).read(localeProvider), const Locale('en'));
    expect((await _container(device: const Locale('uk'))).read(localeProvider), const Locale('en'));
  });

  test('wybrany język i motyw zostają po ponownym uruchomieniu', () async {
    final first = await _container(device: const Locale('pl'));
    first.read(localeProvider.notifier).set(const Locale('en'));
    first.read(themeModeProvider.notifier).set(ThemeMode.dark);

    final second = await _container(device: const Locale('pl'));
    expect(second.read(localeProvider), const Locale('en'));
    expect(second.read(themeModeProvider), ThemeMode.dark);
  });
}
