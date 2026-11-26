import 'package:flutter/foundation.dart';

import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/local_store.dart';
import '../../core/shift.dart';
import 'data/handoff.dart';
import 'data/handoffs_repository.dart';
import 'handoff_draft.dart';

/// Write a handoff (F2): From / To (the last pair used on this phone; first time Night → Morning),
/// note, pending items, Incident, Send handoff.
class WriteController extends ChangeNotifier {
  WriteController({required this.repository, required this.store, required this.analytics})
    : draft = HandoffDraft(
        from: Shift.tryParse(store.lastFrom) ?? Shift.night,
        to: Shift.tryParse(store.lastTo) ?? Shift.morning,
      );

  final HandoffsRepository repository;
  final LocalStore store;
  final Analytics analytics;
  final HandoffDraft draft;

  bool busy = false;
  AppFailure? failure;
  bool _disposed = false;

  bool get canSend => draft.isValid && !busy;

  void setFrom(Shift s) {
    draft.from = s;
    _notify();
  }

  void setTo(Shift s) {
    draft.to = s;
    _notify();
  }

  void setNote(String v) {
    draft.note = v;
    _notify();
  }

  void setIncident(bool v) {
    draft.incident = v;
    _notify();
  }

  /// "+ Add pending item": a new empty row (up to 10). Answers its index, or null when full.
  int? addItem() {
    if (!draft.canAddItem) return null;
    draft.items.add('');
    _notify();
    return draft.items.length - 1;
  }

  void setItem(int i, String v) {
    draft.items[i] = v;
    _notify();
  }

  void removeItem(int i) {
    draft.items.removeAt(i);
    _notify();
  }

  /// The handoff as saved, or null (then [failure] says why).
  Future<Handoff?> send() async {
    if (!canSend) return null;
    busy = true;
    failure = null;
    _notify();
    try {
      final h = await repository.create(draft);
      await store.saveLastShifts(draft.from.key, draft.to.key);
      analytics.track(Events.handoffSent, {'incident': '${draft.incident}', 'items': '${draft.cleanItems.length}'});
      return h;
    } on AppFailure catch (e) {
      failure = e;
      return null;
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
