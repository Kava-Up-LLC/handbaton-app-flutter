import 'package:flutter/foundation.dart';

import '../../core/appambit/analytics.dart';
import '../../core/business_code.dart';
import '../../core/errors.dart';
import '../../core/role.dart';
import 'business_session.dart';
import 'data/business_repository.dart';

enum PeekState { none, looking, found, notFound }

/// Join a business (F1): six code boxes, the business card, your name, your role (Staff preselected).
class JoinController extends ChangeNotifier {
  JoinController({required this.businesses, required this.session, required this.analytics});

  final BusinessRepository businesses;
  final BusinessSession session;
  final Analytics analytics;

  String code = '';
  String myName = '';
  Role role = Role.staff;
  PeekState peekState = PeekState.none;
  BusinessPeek? peek;
  bool busy = false;
  AppFailure? failure;
  bool _disposed = false;

  String get cleanName => myName.trim().replaceAll(RegExp(r'\s+'), ' ');
  bool get canJoin => peekState == PeekState.found && cleanName.isNotEmpty && cleanName.length <= 20 && !busy;

  void setName(String v) {
    myName = v;
    _notify();
  }

  void setRole(Role r) {
    role = r;
    _notify();
  }

  /// Every key in the code boxes. Once all six are in, the business is looked up (`peek`).
  Future<void> setCode(String v) async {
    code = BusinessCode.normalize(v);
    peek = null;
    failure = null;
    peekState = PeekState.none;
    _notify();
    if (BusinessCode.isComplete(code)) await lookUp();
  }

  Future<void> lookUp() async {
    final asked = code;
    peekState = PeekState.looking;
    failure = null;
    _notify();
    try {
      final p = await businesses.peek(asked);
      if (asked != code) return; // the code changed while we were asking
      peek = p;
      peekState = PeekState.found;
    } on AppFailure catch (e) {
      if (asked != code) return;
      if (e.kind == FailureKind.notFound || e.kind == FailureKind.badInput) {
        peekState = PeekState.notFound;
      } else {
        peekState = PeekState.none;
        failure = e;
      }
    }
    _notify();
  }

  /// True when this phone is now in the business.
  Future<bool> join() async {
    if (!canJoin) return false;
    busy = true;
    failure = null;
    _notify();
    try {
      await session.join(code: code, myName: cleanName, role: role, businessName: peek!.name);
      analytics.track(Events.businessJoined, {'role': role.key});
      return true;
    } on AppFailure catch (e) {
      if (e.kind == FailureKind.notFound) {
        peekState = PeekState.notFound;
      } else {
        failure = e;
      }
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
