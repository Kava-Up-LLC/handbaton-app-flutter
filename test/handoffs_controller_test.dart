import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/appambit/analytics.dart';
import 'package:handbaton_app/core/errors.dart';
import 'package:handbaton_app/core/local_store.dart';
import 'package:handbaton_app/core/shift.dart';
import 'package:handbaton_app/features/handoffs/data/handoff.dart';
import 'package:handbaton_app/features/handoffs/detail_controller.dart';
import 'package:handbaton_app/features/handoffs/handoffs_controller.dart';
import 'package:handbaton_app/features/handoffs/receive_outcome.dart';
import 'package:handbaton_app/features/handoffs/write_controller.dart';
import 'package:handbaton_app/features/items/items_controller.dart';

import 'fakes.dart';

void expectEvent((String, Map<String, String>) e, String name, Map<String, String> props) {
  expect(e.$1, name);
  expect(e.$2, props);
}

void main() {
  late FakeCloud cloud;
  late RecordingAnalytics analytics;

  HandoffsController handoffs({String role = 'staff'}) {
    cloud = FakeCloud(myRole: role);
    analytics = RecordingAnalytics();
    final s = fakeServices(cloud, analytics: analytics);
    return HandoffsController(repository: s.handoffs, session: s.session, analytics: analytics);
  }

  group('Handoffs', () {
    test('the For you card is the newest handoff from someone else not received yet', () async {
      final c = handoffs();
      cloud.addHandoff(author: 'Luis', from: 'afternoon', to: 'night', receivedBy: 'Ana');
      final ana = cloud.addHandoff(incident: true, pending: ['Call the freezer tech back']);
      await c.load();
      expect(c.failure, isNull);
      expect(c.topCard!.id, ana['id']);
      expect(c.topCard!.incident, isTrue);
      expect(c.topCard!.itemsOpen, 1);
      expect(c.today.map((h) => h.id), isNot(contains(ana['id'])));
      expect(c.today.length, 1);
    });

    test('receive ok: saved with my name, stays on top as received, analytics with minutes', () async {
      final c = handoffs();
      final h = cloud.addHandoff(minutes: 7);
      await c.load();
      final outcome = await c.receive(c.topCard!);
      expect(outcome, isA<Received>());
      expect((outcome as Received).handoff.receivedByName, 'Luis');
      expect(c.topCard!.id, h['id']);
      expect(c.topCard!.received, isTrue);
      expect(c.topCard!.receivedByMe, isTrue);
      expectEvent(analytics.events.last, Events.handoffReceived, {'minutes_after': '7'});
    });

    test('already received by someone else a second before: "Already received by Paula", nothing changes', () async {
      final c = handoffs();
      final h = cloud.addHandoff();
      cloud.receivedElsewhere[h['id'] as String] = 'Paula';
      await c.load();
      final outcome = await c.receive(c.topCard!);
      expect(outcome, isA<AlreadyReceived>());
      expect((outcome as AlreadyReceived).byName, 'Paula');
      expect(c.failure, isNull);
      expect(c.justReceived, isNull);
      expect(c.topCard, isNull); // after the refresh it's received by Paula: no For you card
      expect(c.today.single.receivedByName, 'Paula');
    });

    test('own handoff: no For you card, and the cloud refuses it anyway', () async {
      final c = handoffs();
      final mine = cloud.addHandoff(byMe: true);
      await c.load();
      expect(c.topCard, isNull);
      final outcome = await c.receive(Handoff.fromJson(mine));
      expect(outcome, isA<OwnHandoff>());
      expect(Handoff.fromJson(mine).canReceive, isFalse);
    });

    test('no connection: the failure is shown, Retry loads again', () async {
      final c = handoffs();
      cloud.offline = true;
      await c.load();
      expect(c.failure!.kind, FailureKind.noConnection);
      expect(c.failure!.title, 'No connection');
      expect(c.failure!.message, 'Handoffs need internet to send and confirm.');
      cloud.offline = false;
      cloud.addHandoff();
      await c.load();
      expect(c.failure, isNull);
      expect(c.topCard, isNotNull);
    });

    test('managers: not received first, the filter, counts and its analytics', () async {
      final c = handoffs(role: 'manager');
      cloud.addHandoff(author: 'Luis', receivedBy: 'Ana');
      final late = cloud.addHandoff(status: 'not_received', minutes: 37);
      cloud.addHandoff(byMe: true, from: 'morning', to: 'afternoon');
      await c.load();
      expect(c.countAll, 3);
      expect(c.countNotReceived, 1);
      // The not-received one is also the newest for me, so it's the For you card.
      expect(c.topCard!.id, late['id']);
      await c.setNotReceivedOnly(true);
      expect(c.topCard, isNull);
      expect(c.today.single.id, late['id']);
      expectEvent(analytics.events.last, Events.managerFilterUsed, {'filter': 'not_received'});
    });

    test('managers see a not-received handoff pinned above Today', () async {
      final c = handoffs(role: 'manager');
      final late = cloud.addHandoff(status: 'not_received', minutes: 37);
      cloud.addHandoff(author: 'Marta', from: 'morning', to: 'afternoon'); // the newest: For you
      await c.load();
      expect(c.pinned.single.id, late['id']);
      expect(c.today, isEmpty);
    });
  });

  group('Write', () {
    test('remembers the last pair; sends and saves it', () async {
      cloud = FakeCloud();
      final store = MemoryStore(deviceId: me, businessId: bizId, myName: 'Luis', myRole: 'staff');
      final s = fakeServices(cloud, store: store);
      final w = WriteController(repository: s.handoffs, store: store, analytics: s.analytics);
      expect((w.draft.from, w.draft.to), (Shift.night, Shift.morning));
      w
        ..setFrom(Shift.morning)
        ..setTo(Shift.afternoon)
        ..setNote('Fix the receipt printer')
        ..setIncident(true);
      final i = w.addItem()!;
      w.setItem(i, 'Order more napkins');
      final h = await w.send();
      expect(h!.to, Shift.afternoon);
      expect(h.incident, isTrue);
      expect(h.itemsOpen, 1);
      expect((store.lastFrom, store.lastTo), ('morning', 'afternoon'));
      final again = WriteController(repository: s.handoffs, store: store, analytics: s.analytics);
      expect((again.draft.from, again.draft.to), (Shift.morning, Shift.afternoon));
      expectEvent((s.analytics as RecordingAnalytics).events.last, Events.handoffSent, {
        'incident': 'true',
        'items': '1',
      });
    });

    test('a Send that timed out after the cloud saved it: Send again keeps one handoff', () async {
      cloud = FakeCloud()..timeOutAfterSave = true;
      final s = fakeServices(cloud);
      final w = WriteController(repository: s.handoffs, store: s.store, analytics: s.analytics)
        ..setNote('Freezer 2 alarm went off at 3:10.');
      expect(await w.send(), isNull);
      expect(w.failure!.kind, FailureKind.noConnection);
      expect(cloud.handoffs.length, 1); // saved anyway
      cloud.timeOutAfterSave = false;
      final h = await w.send();
      expect(h!.id, w.draft.id);
      expect(cloud.handoffs.length, 1);
      expect(cloud.calls.where((c) => c == 'handoff:create').length, 2);
    });

    test("can't send with an empty note or From = To", () async {
      cloud = FakeCloud();
      final s = fakeServices(cloud);
      final w = WriteController(repository: s.handoffs, store: s.store, analytics: s.analytics);
      expect(w.canSend, isFalse);
      w.setNote('ok');
      w.setTo(Shift.night);
      expect(w.canSend, isFalse);
      expect(await w.send(), isNull);
      expect(cloud.calls, isEmpty);
    });
  });

  group('Pending items', () {
    test('close once; ALREADY_CLOSED changes nothing', () async {
      cloud = FakeCloud();
      final s = fakeServices(cloud);
      cloud.addHandoff(pending: ['Call the freezer tech back', 'Restock cups']);
      final c = ItemsController(repository: s.items, analytics: s.analytics);
      await c.load();
      expect(c.open.length, 2);
      final first = c.open.first;
      expect(await c.close(first), CloseOutcome.closed);
      expect(c.open.length, 1);
      expect(c.closed.single.closedByName, 'Luis');
      expect(await c.close(first), CloseOutcome.alreadyClosed);
      expect(c.failure, isNull);
    });

    test('detail: close an item and receive', () async {
      cloud = FakeCloud();
      final s = fakeServices(cloud);
      final h = cloud.addHandoff(pending: ['Call the freezer tech back']);
      final d = DetailController(
        handoffId: h['id'] as String,
        handoffs: s.handoffs,
        items: s.items,
        analytics: s.analytics,
      );
      await d.load();
      expect(d.handoff!.items.single.closed, isFalse);
      expect(await d.close(d.handoff!.items.single), CloseOutcome.closed);
      expect(d.handoff!.items.single.closedByName, 'Luis');
      expect(d.handoff!.itemsOpen, 0);
      expect(await d.receive(), isA<Received>());
      expect(d.handoff!.received, isTrue);
    });

    test('carried label: this shift → none, then "2nd shift"', () {
      PendingItem item(int carried) => PendingItem.fromJson({
        'id': 'item-00000001',
        'text': 'x',
        'handoff_id': 'handoff-0001',
        'from_shift': 'night',
        'to_shift': 'morning',
        'author_name': 'Ana',
        'carried': carried,
      });
      expect(item(0).carriedLabel, isNull);
      expect(item(1).carriedLabel, '2nd shift');
      expect(item(2).carriedLabel, '3rd shift');
    });
  });
}
