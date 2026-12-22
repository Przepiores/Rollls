import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'backend/backend.dart';
import 'backend/firebase_backend.dart';
import 'backend/firebase_config.dart';
import 'backend/offline_backend.dart';
import 'state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Load brand fonts before the first frame, so chips are not measured with a fallback font.
  GoogleFonts.fredoka(fontWeight: FontWeight.w600);
  GoogleFonts.nunito(fontWeight: FontWeight.w700);
  // Bez sieci albo przy zablokowanym serwerze czcionek nie czekamy w nieskończoność.
  await GoogleFonts.pendingFonts().timeout(const Duration(seconds: 5)).catchError((_) => const <void>[]);

  final backend = await startBackend();
  final prefs = await SharedPreferences.getInstance();
  runApp(
    ProviderScope(
      overrides: [
        backendProvider.overrideWith(() => BackendController(backend)),
        preferencesProvider.overrideWithValue(prefs),
        deviceLocaleProvider.overrideWithValue(WidgetsBinding.instance.platformDispatcher.locale),
      ],
      child: const IceRollsApp(),
    ),
  );
}

/// Tryb demo (dane w pamięci, konto właściciela) tylko przy `--dart-define=BACKEND=local`.
/// W każdym innym przypadku Firebase albo, gdy nie wstanie, menu tylko do odczytu.
Future<Backend> startBackend() async {
  if (FirebaseConfig.forceLocal) return LocalBackend();
  return await _connectFirebase() ?? OfflineBackend(reconnect: _connectFirebase);
}

Future<Backend?> _connectFirebase() async {
  final options = FirebaseConfig.currentOptions;
  if (!FirebaseConfig.isConfigured || options == null) return null;
  try {
    // Na webie Firebase dociąga skrypty z www.gstatic.com. Gdy są zablokowane
    // (np. przez bloker reklam), inicjalizacja nigdy się nie kończy, a ekran
    // zostawał biały. Po limicie czasu pokazujemy menu tylko do odczytu.
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(options: options).timeout(const Duration(seconds: 12));
      // Menu i karta pieczątek działają też bez sieci, z pamięci podręcznej.
      FirebaseFirestore.instance.settings = const Settings(persistenceEnabled: true);
    }
    return FirebaseBackend();
  } catch (e) {
    debugPrint('Firebase: $e');
    return null;
  }
}
