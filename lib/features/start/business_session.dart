import 'package:flutter/foundation.dart';

import '../../core/local_store.dart';
import '../../core/role.dart';
import 'data/business_repository.dart';

/// The business this phone is in, shared by every screen: id, name, code, my name and role, the team.
/// Starts from what the phone remembers and is filled in by `business.get`.
class BusinessSession extends ChangeNotifier {
  BusinessSession({required this.store, required this.businesses})
    : name = store.businessName ?? '',
      code = store.businessCode ?? '';

  final LocalStore store;
  final BusinessRepository businesses;

  String name;
  String code;
  List<Member> members = const [];

  String? get businessId => store.businessId;
  bool get hasBusiness => store.businessId != null;
  String get myName => store.myName ?? '';
  Role get myRole => Role.parse(store.myRole);
  bool get isManager => myRole == Role.manager;

  /// Everyone but me: the people a new handoff is sent to ("Sent to 4 people").
  int get othersCount => members.isEmpty ? 0 : members.length - 1;

  /// Reads the business again (and keeps this phone's push address current). Throws `AppFailure`.
  Future<void> refresh() async {
    final id = businessId;
    if (id == null) return;
    final info = await businesses.get(id);
    name = info.name;
    code = info.code;
    members = info.members;
    await store.saveBusinessInfo(name: name, code: code, myName: info.myName, myRole: info.myRole.key);
    notifyListeners();
  }

  /// Creates the business; this phone is its first member. Throws `AppFailure`.
  Future<void> create({required String name, required String myName, required Role role}) async {
    final r = await businesses.create(name: name, myName: myName, role: role);
    await store.saveBusiness(businessId: r.businessId, myName: myName, myRole: role.key, name: name, code: r.code);
    this.name = name;
    code = r.code;
    members = [(name: myName, role: role)];
    notifyListeners();
  }

  /// Joins the business with [code]. Throws `AppFailure`.
  Future<void> join({
    required String code,
    required String myName,
    required Role role,
    required String businessName,
  }) async {
    final id = await businesses.join(code: code, myName: myName, role: role);
    await store.saveBusiness(businessId: id, myName: myName, myRole: role.key, name: businessName, code: code);
    name = businessName;
    this.code = code;
    notifyListeners();
    try {
      await refresh();
    } catch (_) {
      // Handoffs reads it again and shows its own banner.
    }
  }
}
