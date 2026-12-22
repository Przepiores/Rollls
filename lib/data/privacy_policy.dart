import 'models.dart';

/// SZKIC polityki prywatności. Do sprawdzenia i uzupełnienia przez właściciela
/// sklepu (dane firmy, okresy przechowywania), najlepiej z prawnikiem.
/// Dopóki [isDraft] jest true, ekran pokazuje wyraźne oznaczenie „szkic”.
const isDraft = true;

/// Data ostatniej zmiany treści.
const updatedOn = '2026-12-22';

/// Sekcje polityki: nagłówek i treść, po polsku i angielsku.
const sections = <(LocalizedText, LocalizedText)>[
  (
    LocalizedText('Kto przetwarza dane', 'Who processes your data'),
    LocalizedText(
      'Administratorem danych jest właściciel lokalu Ice Rolls, ul. Kuźnicza 10, Wrocław '
          '[UZUPEŁNIĆ: pełna nazwa firmy, NIP, adres e-mail do kontaktu w sprawie danych].',
      'The data controller is the owner of Ice Rolls, Kuźnicza 10, Wrocław '
          '[TO FILL IN: company name, tax ID, contact e-mail for data requests].',
    ),
  ),
  (
    LocalizedText('Jakie dane zbieramy', 'What we collect'),
    LocalizedText(
      'Przy zakładaniu konta: imię (lub nazwę z konta Google) i adres e-mail. Przy korzystaniu z karty: '
          'liczbę pieczątek, wydane nagrody i datę ostatniej pieczątki. Jeśli wyrazisz zgodę marketingową, '
          'zapisujemy ją razem z datą udzielenia. Przy każdej zmianie pieczątek zapisujemy, które konto obsługi '
          'ją zrobiło. Nie zbieramy lokalizacji ani danych płatniczych.',
      'When you create an account: your name (or the name from your Google account) and e-mail address. '
          'When you use the card: number of stamps, rewards redeemed and the date of the last stamp. If you give '
          'marketing consent, we store it together with the date. For every stamp change we record which staff '
          'account made it. We do not collect location or payment data.',
    ),
  ),
  (
    LocalizedText('Po co', 'Why'),
    LocalizedText(
      'Prowadzenie karty lojalnościowej (art. 6 ust. 1 lit. b RODO), wysyłanie informacji o promocjach tylko za '
          'Twoją zgodą (art. 6 ust. 1 lit. a RODO) oraz ochrona przed nadużyciami przez dziennik zmian pieczątek '
          '(art. 6 ust. 1 lit. f RODO). Właściciel sklepu może zobaczyć listę klientów z adresami e-mail.',
      'Running the loyalty card (Art. 6(1)(b) GDPR), sending promotions only with your consent (Art. 6(1)(a) '
          'GDPR) and preventing abuse with a log of stamp changes (Art. 6(1)(f) GDPR). The shop owner can see the '
          'list of customers with their e-mail addresses.',
    ),
  ),
  (
    LocalizedText('Kto jeszcze ma dostęp', 'Who else has access'),
    LocalizedText(
      'Dane są przechowywane w usłudze Google Firebase (Google Ireland Ltd.), która działa na nasze zlecenie. '
          'Część danych może być przetwarzana poza EOG na podstawie standardowych klauzul umownych '
          '[UZUPEŁNIĆ: region bazy danych z konsoli Firebase]. Nie sprzedajemy ani nie udostępniamy danych innym firmom.',
      'Data is stored in Google Firebase (Google Ireland Ltd.), which processes it on our behalf. Some data may be '
          'processed outside the EEA under standard contractual clauses [TO FILL IN: database region from the '
          'Firebase console]. We do not sell or share your data with other companies.',
    ),
  ),
  (
    LocalizedText('Jak długo', 'How long'),
    LocalizedText(
      'Do usunięcia konta. Dziennik zmian pieczątek przechowujemy [UZUPEŁNIĆ: np. 12 miesięcy]. '
          'Zgodę marketingową możesz wycofać w każdej chwili przełącznikiem w zakładce Więcej.',
      'Until you delete your account. The stamp change log is kept for [TO FILL IN: e.g. 12 months]. '
          'You can withdraw marketing consent at any time with the switch in the More tab.',
    ),
  ),
  (
    LocalizedText('Twoje prawa', 'Your rights'),
    LocalizedText(
      'Masz prawo dostępu do danych, ich poprawienia, usunięcia, ograniczenia przetwarzania, przeniesienia oraz '
          'sprzeciwu. Konto razem z pieczątkami usuniesz sam w zakładce Więcej → Usuń konto. Możesz też złożyć '
          'skargę do Prezesa Urzędu Ochrony Danych Osobowych (uodo.gov.pl).',
      'You have the right to access, correct, delete, restrict, port and object to the processing of your data. '
          'You can delete your account with its stamps yourself in More → Delete account. You can also lodge a '
          'complaint with the Polish data protection authority (uodo.gov.pl).',
    ),
  ),
];
