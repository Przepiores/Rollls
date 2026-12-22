# Rollls

Aplikacja **Ice Rolls** (lody tajskie rolowane i gofry, Kuźnicza 10, Wrocław), napisana we Flutterze na Androida, iOS i przeglądarkę (PWA: https://przepiores.github.io/Rollls/).

## Co robi

- **Start:** powitanie, status „Otwarte do…” (liczony w czasie Wrocławia), promocje, skrót do karty pieczątek, nowości.
- **Menu:** kategorie w kolorach rolek z logo, ceny i opisy, etykiety „Nowość” i „Bestseller”.
- **Pieczątki:** karta 10 pieczątek (10. lód gratis). Klient pokazuje swój kod QR, obsługa skanuje go w panelu i dopisuje pieczątki albo wydaje nagrodę.
- **Więcej:** adres z nawigacją, godziny i dni specjalne, Instagram i Facebook, język PL/EN i motyw (zapamiętywane), zgoda marketingowa z datą, usuwanie konta, polityka prywatności (szkic do sprawdzenia).
- **Panel sklepu** (konto właściciela): karta klienta, menu i ceny, promocje z terminem, godziny otwarcia.

## Dane i konta: Firebase (plan Spark)

- **Firestore** trzyma menu, promocje, dane lokalu, profile klientów z pieczątkami i dziennik zmian (`auditLog`). Model danych: `lib/backend/codec.dart`.
- **Firebase Auth**: logowanie Google i e-mail z hasłem.
- Bez Cloud Functions i Storage (darmowy plan Spark). Bezpieczeństwo trzymają reguły `firestore.rules`: admin to dokument `admins/<e-mail>` z polem `role: "owner"`, dodawany ręcznie w konsoli. Każda zmiana pieczątek musi w tym samym zapisie dodać wpis do `auditLog`.
- Konfiguracja klienta (projekt `ice-rolls-c550f`) jest w `lib/backend/firebase_config.dart`. To nie są sekrety.

Gdy Firebase nie odpowiada (brak sieci, bloker skryptów na webie), aplikacja pokazuje wbudowane menu tylko do odczytu, pasek „Brak połączenia” i „Spróbuj ponownie”. Logowanie i pieczątki są wtedy wyłączone.

**Tryb demo** (dane w pamięci, każde logowanie daje konto właściciela z 7 pieczątkami) działa tylko z `--dart-define=BACKEND=local`.

## Uruchomienie

Wymaga Fluttera 3.47.7.

```bash
flutter pub get
flutter run -d chrome                           # z Firebase
flutter run -d chrome --dart-define=BACKEND=local  # tryb demo bez serwera
flutter analyze
flutter test
```

Testy reguł bazy (emulator Firestore, wymaga Javy 21 i Node 22):

```bash
cd firestore-tests
npm ci
npm test
```

## GitHub Actions

| Workflow | Kiedy | Co robi |
| --- | --- | --- |
| `ci.yml` | każdy PR, push na `main` | `flutter analyze`, `flutter test` |
| `firebase.yml` | zmiany reguł | testy reguł na emulatorze; na `main` wdraża reguły (sekret `FIREBASE_SERVICE_ACCOUNT`) |
| `deploy.yml` | push na `main` | analyze, testy, potem strona PWA na GitHub Pages |
| `android-apk.yml` | push na `main`, ręcznie | APK w zakładce Releases |

APK jest podpisany stałym kluczem z sekretów `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`. Bez nich dostaje klucz debug. Klucza nie trzymamy w repozytorium.

## Struktura

```
lib/
  main.dart             start: Firebase, tryb offline albo demo
  app.dart              router i motyw
  state.dart            stan: źródło danych, język, motyw, sesja, karta
  backend/              Backend (interfejs), FirebaseBackend, OfflineBackend, LocalBackend (demo)
  data/                 modele, wbudowane menu, godziny, czas Wrocławia, polityka prywatności
  loyalty/              kody QR na pieczątki (tylko tryb demo)
  screens/              ekrany klienta i panel sklepu (screens/admin)
  widgets/              szachownica, skrzydła, karta pieczątek, pasek offline
  l10n/                 tłumaczenia PL i EN (pliki .arb)
firestore.rules         reguły bazy
firestore-tests/        testy reguł
tool/generate_icons.py  ikony aplikacji
```
