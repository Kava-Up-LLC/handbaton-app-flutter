import 'package:flutter/foundation.dart';

import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/role.dart';
import 'business_session.dart';

/// New business (F1): business name, your name, your role (Manager preselected), Create business.
class CreateController extends ChangeNotifier {
  CreateController({required this.session, required this.analytics});

  final BusinessSession session;
  final Analytics analytics;

  String businessName = '';
  String myName = '';
  Role role = Role.manager;
  bool busy = false;
  AppFailure? failure;
  bool _disposed = false;

  static String _clean(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');
  String get cleanBusinessName => _clean(businessName);
  String get cleanMyName => _clean(myName);

  bool get canCreate =>
      !busy &&
      cleanBusinessName.isNotEmpty &&
      cleanBusinessName.length <= 40 &&
      cleanMyName.isNotEmpty &&
      cleanMyName.length <= 20;

  void setBusinessName(String v) {
    businessName = v;
    _notify();
  }

  void setMyName(String v) {
    myName = v;
    _notify();
  }

  void setRole(Role r) {
    role = r;
    _notify();
  }

  /// True when the business exists and this phone is in it.
  Future<bool> create() async {
    if (!canCreate) return false;
    busy = true;
    failure = null;
    _notify();
    try {
      await session.create(name: cleanBusinessName, myName: cleanMyName, role: role);
      analytics.track(Events.businessCreated);
      return true;
    } on AppFailure catch (e) {
      failure = e;
      return false;
    } finally {
      busy = false;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
