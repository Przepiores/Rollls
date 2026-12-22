import 'dart:async';

import '../data/menu_data.dart' as bundled;
import '../data/models.dart';
import '../data/schedule.dart';
import '../data/shop_data.dart' as bundled;
import '../loyalty/stamp_claims.dart';
import 'backend.dart';

/// Firebase jest skonfigurowany, ale nie udało się z nim połączyć (brak sieci,
/// zablokowane skrypty na webie). Klient widzi wbudowane menu tylko do odczytu,
/// a logowanie, pieczątki i panel sklepu są wyłączone, dopóki nie spróbuje ponownie.
///
/// To NIE jest tryb demo: konta demo z pieczątkami daje tylko `BACKEND=local`.
class OfflineBackend implements Backend {
  OfflineBackend({required this.reconnect});

  /// Próbuje jeszcze raz połączyć się z Firebase. Zwraca działający backend albo null.
  final Future<Backend?> Function() reconnect;

  static const _offline = AuthException(AuthError.network);

  @override
  bool get isRemote => true;
  @override
  bool get isOffline => true;

  @override
  Stream<List<MenuCategory>> categories() => Stream.value(bundled.categories);
  @override
  Stream<List<MenuItem>> menuItems() => Stream.value(bundled.menuItems);
  @override
  Stream<List<Promotion>> promotions() => Stream.value(bundled.promotions);
  @override
  Stream<Shop> shop() => Stream.value(bundled.shop);

  @override
  Stream<Session?> session() => Stream.value(null);
  @override
  Stream<StampCard> stampCard(String uid) => Stream.value(const StampCard());
  @override
  StampCodeService? get stampCodes => null;
  @override
  String customerCode(String uid) => '';
  @override
  String? customerUidFromCode(String raw) => null;
  @override
  Stream<Customer?> customer(String uid) => Stream.value(null);

  @override
  Future<void> signInWithEmail(String email, String password) => Future.error(_offline);
  @override
  Future<void> registerWithEmail({required String name, required String email, required String password}) =>
      Future.error(_offline);
  @override
  Future<void> sendPasswordReset(String email) => Future.error(_offline);
  @override
  Future<void> signInWithGoogle() => Future.error(_offline);
  @override
  Future<void> signOut() async {}
  @override
  Future<void> setMarketingConsent(bool value) => Future.error(_offline);
  @override
  Future<void> deleteAccount({String? password}) => Future.error(_offline);

  @override
  Future<void> addStamps(String uid, int count) => Future.error(_offline);
  @override
  Future<void> redeemReward(String uid) => Future.error(_offline);
  @override
  Future<bool> hasMenuData() async => false;
  @override
  Future<int> uploadBundledData() => Future.error(_offline);
  @override
  Stream<List<AdminMenuItem>> adminMenuItems() => Stream.value(const []);
  @override
  String newMenuItemId() => '';
  @override
  Future<void> saveMenuItem(MenuItem item, {required bool active, required int sortOrder}) => Future.error(_offline);
  @override
  Future<void> setMenuItemActive(String id, bool active) => Future.error(_offline);
  @override
  Future<void> deleteMenuItem(String id) => Future.error(_offline);
  @override
  Future<void> saveCategoryNote(String categoryId, LocalizedText? note) => Future.error(_offline);
  @override
  Stream<List<AdminPromotion>> adminPromotions() => Stream.value(const []);
  @override
  String newPromotionId() => '';
  @override
  Future<void> savePromotion(AdminPromotion promotion) => Future.error(_offline);
  @override
  Future<void> deletePromotion(String id) => Future.error(_offline);
  @override
  Future<void> saveHours(List<DayHours?> hours, List<SpecialDay> specialDays) => Future.error(_offline);

  @override
  Stream<List<Worker>> workers() => Stream.value(const []);
  @override
  String newWorkerId() => '';
  @override
  Future<void> saveWorker(Worker worker) => Future.error(_offline);
  @override
  Future<void> deleteWorker(String id) => Future.error(_offline);
  @override
  Stream<List<Shift>> weekShifts(DateTime monday) => Stream.value(const []);
  @override
  Future<List<Shift>> loadWeekShifts(DateTime monday) => Future.error(_offline);
  @override
  Future<void> saveWeekShifts(DateTime monday, List<Shift> shifts) => Future.error(_offline);
}
