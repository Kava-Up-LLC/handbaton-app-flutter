import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

/// What the phone remembers (spec §2 rule 1 + §3): who it is, its business, its name and role, the
/// last shift pair used, and whether it already asked for notifications. Handoffs are never kept:
/// always online.
abstract interface class LocalStore {
  String get deviceId;
  String? get businessId;
  String? get businessName;
  String? get businessCode;
  String? get myName;
  String? get myRole;
  String? get lastFrom;
  String? get lastTo;
  bool get askedPush;

  Future<void> saveBusiness({
    required String businessId,
    required String myName,
    required String myRole,
    String? name,
    String? code,
  });
  Future<void> saveBusinessInfo({required String name, required String code, String? myName, String? myRole});
  Future<void> saveLastShifts(String from, String to);
  Future<void> markAskedPush();
}

class PrefsStore implements LocalStore {
  PrefsStore._(this._prefs, this.deviceId);

  static Future<PrefsStore> open() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('device_id');
    if (id == null) {
      id = const Uuid().v4();
      await prefs.setString('device_id', id);
    }
    return PrefsStore._(prefs, id);
  }

  final SharedPreferences _prefs;

  @override
  final String deviceId;

  @override
  String? get businessId => _prefs.getString('business_id');
  @override
  String? get businessName => _prefs.getString('business_name');
  @override
  String? get businessCode => _prefs.getString('business_code');
  @override
  String? get myName => _prefs.getString('my_name');
  @override
  String? get myRole => _prefs.getString('my_role');
  @override
  String? get lastFrom => _prefs.getString('last_from');
  @override
  String? get lastTo => _prefs.getString('last_to');
  @override
  bool get askedPush => _prefs.getBool('asked_push') ?? false;

  @override
  Future<void> saveBusiness({
    required String businessId,
    required String myName,
    required String myRole,
    String? name,
    String? code,
  }) async {
    await _prefs.setString('business_id', businessId);
    await _prefs.setString('my_name', myName);
    await _prefs.setString('my_role', myRole);
    if (name != null) await _prefs.setString('business_name', name);
    if (code != null) await _prefs.setString('business_code', code);
  }

  @override
  Future<void> saveBusinessInfo({required String name, required String code, String? myName, String? myRole}) async {
    await _prefs.setString('business_name', name);
    await _prefs.setString('business_code', code);
    if (myName != null) await _prefs.setString('my_name', myName);
    if (myRole != null) await _prefs.setString('my_role', myRole);
  }

  @override
  Future<void> saveLastShifts(String from, String to) async {
    await _prefs.setString('last_from', from);
    await _prefs.setString('last_to', to);
  }

  @override
  Future<void> markAskedPush() => _prefs.setBool('asked_push', true);
}

/// For tests: nothing leaves memory.
class MemoryStore implements LocalStore {
  MemoryStore({
    this.deviceId = 'device-test-0001',
    this.businessId,
    this.businessName,
    this.businessCode,
    this.myName,
    this.myRole,
    this.lastFrom,
    this.lastTo,
    this.askedPush = false,
  });

  @override
  final String deviceId;
  @override
  String? businessId;
  @override
  String? businessName;
  @override
  String? businessCode;
  @override
  String? myName;
  @override
  String? myRole;
  @override
  String? lastFrom;
  @override
  String? lastTo;
  @override
  bool askedPush;

  @override
  Future<void> saveBusiness({
    required String businessId,
    required String myName,
    required String myRole,
    String? name,
    String? code,
  }) async {
    this.businessId = businessId;
    this.myName = myName;
    this.myRole = myRole;
    if (name != null) businessName = name;
    if (code != null) businessCode = code;
  }

  @override
  Future<void> saveBusinessInfo({required String name, required String code, String? myName, String? myRole}) async {
    businessName = name;
    businessCode = code;
    if (myName != null) this.myName = myName;
    if (myRole != null) this.myRole = myRole;
  }

  @override
  Future<void> saveLastShifts(String from, String to) async {
    lastFrom = from;
    lastTo = to;
  }

  @override
  Future<void> markAskedPush() async => askedPush = true;
}
