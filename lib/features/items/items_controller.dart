import '../../core/appambit/analytics.dart';
import '../../core/errors.dart';
import '../../core/loadable.dart';
import '../handoffs/data/handoff.dart';
import '../handoffs/detail_controller.dart';
import 'data/items_repository.dart';

/// Open items (F5): what carries over until someone closes it, newest first, and what was closed
/// today. Anyone can close an item, once. Reloads every 5 seconds while on screen.
class ItemsController extends LoadableController {
  ItemsController({required this.repository, required this.analytics});

  final ItemsRepository repository;
  final Analytics analytics;

  List<PendingItem> open = const [];
  List<PendingItem> closed = const [];
  String? closingId;

  bool get isEmpty => loaded && open.isEmpty && closed.isEmpty;

  @override
  Future<void> fetch() async {
    final r = await repository.list();
    open = r.open;
    closed = r.closed;
  }

  Future<CloseOutcome> close(PendingItem item) async {
    if (closingId != null) return CloseOutcome.failed;
    closingId = item.id;
    notify();
    try {
      await repository.close(item.id);
      analytics.track(Events.itemClosed);
      return CloseOutcome.closed;
    } on AppFailure catch (e) {
      if (e.kind == FailureKind.alreadyClosed) return CloseOutcome.alreadyClosed;
      fail(e);
      return CloseOutcome.failed;
    } finally {
      closingId = null;
      await refresh();
    }
  }
}
