import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/app.dart';
import 'package:handbaton_app/core/appambit/analytics.dart';
import 'package:handbaton_app/core/local_store.dart';

import 'fakes.dart';

/// The main screens with a fake cloud, on an iPhone-sized screen (390×844, design/screens/).
void main() {
  Future<void> pumpApp(
    WidgetTester tester,
    FakeCloud cloud, {
    MemoryStore? store,
    bool inBusiness = true,
    FakePush? push,
    FakeDiagnostics? diagnostics,
    RecordingAnalytics? analytics,
  }) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final services = fakeServices(
      cloud,
      inBusiness: inBusiness,
      store: store,
      push: push,
      diagnostics: diagnostics,
      analytics: analytics,
    );
    await tester.pumpWidget(App(services: services));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('Start → Create a business → code, me as Manager → Go to handoffs asks once → empty Handoffs', (
    tester,
  ) async {
    final cloud = FakeCloud(myName: 'Marta', myRole: 'manager')..members.clear();
    final push = FakePush();
    final store = MemoryStore(deviceId: me);
    await pumpApp(tester, cloud, store: store, push: push);

    expect(find.text('Pass the shift.\nKnow it was read.'), findsOneWidget);
    await tester.tap(find.text('Create a business'));
    await tester.pumpAndSettle();
    expect(find.text('New business'), findsOneWidget);

    // Create business stays disabled until both names are in.
    final button = find.widgetWithText(FilledButton, 'Create business');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('business_name_field')), 'Corner Café');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('my_name_field')), 'Marta');
    await tester.pump();
    expect(tester.widget<FilledButton>(button).onPressed, isNotNull);

    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('K4M 7TR'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.text('Manager · you'), findsOneWidget);
    expect(store.businessId, bizId);
    expect(store.myRole, 'manager');

    await tester.tap(find.text('Go to handoffs'));
    await tester.pumpAndSettle();
    expect(push.asked, 1);
    expect(store.askedPush, isTrue);
    expect(find.text('No handoffs yet'), findsOneWidget);
    expect(find.text('Write a handoff'), findsOneWidget);
  });

  testWidgets('Join: wrong code says so; right code shows the card; Join Corner Café', (tester) async {
    final cloud = FakeCloud();
    final push = FakePush();
    final store = MemoryStore(deviceId: me);
    await pumpApp(tester, cloud, store: store, push: push);
    await tester.tap(find.text('Join with a code'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('code_input')), 'aaa aaa');
    await tester.pumpAndSettle();
    expect(find.text('No business with that code.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('code_input')), 'k4m 7tr');
    await tester.pumpAndSettle();
    expect(find.text('Corner Café'), findsOneWidget);
    expect(find.text('Created by Marta · 5 people'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('join_name_field')), 'Luis');
    await tester.pump();
    await tester.tap(find.text('Join Corner Café'));
    await tester.pumpAndSettle();
    expect(store.businessId, bizId);
    expect(store.myRole, 'staff');
    expect(push.asked, 1);
    expect(find.text('No handoffs yet'), findsOneWidget);
  });

  testWidgets('For you card → Received → "Received by you" line and the snackbar', (tester) async {
    final cloud = FakeCloud();
    cloud.addHandoff(incident: true, pending: ['Call the freezer tech back', 'Milk delivery: check the count']);
    await pumpApp(tester, cloud);
    expect(find.text('Corner Café'), findsOneWidget);
    expect(find.text('Your shift starts · Morning'), findsOneWidget);
    expect(find.text('Incident'), findsOneWidget);
    expect(find.text('2 pending'), findsOneWidget);
    // Staff see no filter chips.
    expect(find.byKey(const Key('filter_all')), findsNothing);

    await tester.tap(find.byKey(const Key('receive_button')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Received by you'), findsOneWidget);
    expect(find.textContaining('Ana and Marta can see it.'), findsOneWidget);
  });

  testWidgets('Received a second too late: "Already received by Paula"', (tester) async {
    final cloud = FakeCloud();
    final h = cloud.addHandoff();
    cloud.receivedElsewhere[h['id'] as String] = 'Paula';
    await pumpApp(tester, cloud);
    await tester.tap(find.byKey(const Key('receive_button')));
    await tester.pumpAndSettle();
    expect(find.text('Already received by Paula.'), findsOneWidget);
    expect(find.textContaining('Received by Paula'), findsOneWidget);
  });

  testWidgets('+ → write a handoff → back on Handoffs, Waiting, snackbar "Sent to 2 people"', (tester) async {
    final cloud = FakeCloud();
    final analytics = RecordingAnalytics();
    await pumpApp(tester, cloud, analytics: analytics);
    await tester.tap(find.byKey(const Key('tab_write_handoff')));
    await tester.pumpAndSettle();
    expect(find.text('New handoff'), findsOneWidget);
    final send = find.widgetWithText(FilledButton, 'Send handoff');
    expect(tester.widget<FilledButton>(send).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('note_field')), 'Freezer 2 alarm went off at 3:10.');
    await tester.tap(find.byKey(const Key('add_item')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('item_field_0')), 'Call the freezer tech back');
    await tester.tap(find.byKey(const Key('incident_switch')));
    await tester.pump();
    await tester.tap(send);
    await tester.pumpAndSettle();

    expect(find.text('New handoff'), findsNothing);
    expect(find.textContaining('Sent to 2 people.'), findsOneWidget);
    expect(find.textContaining('Waiting for Morning.'), findsOneWidget);
    expect(find.text('Waiting'), findsOneWidget);
    expect(find.text('Incident'), findsOneWidget);
    expect(find.text('1 pending'), findsOneWidget);
    expect(find.textContaining('From you'), findsOneWidget);
    expect(analytics.events.map((e) => e.$1), contains(Events.handoffSent));
  });

  testWidgets('"Sent to" counts who is in the business now, not the list loaded earlier', (tester) async {
    final cloud = FakeCloud()..members.clear(); // only me when the app loads
    await pumpApp(tester, cloud);
    cloud.members.add({'name': 'Marta', 'role': 'manager'}); // Marta joins after that
    await tester.tap(find.byKey(const Key('tab_write_handoff')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('note_field')), 'Freezer 2 alarm went off at 3:10.');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send handoff'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sent to 1 person.'), findsOneWidget);
  });

  testWidgets('Incident: tapping the row text turns it on, like tapping the switch', (tester) async {
    await pumpApp(tester, FakeCloud());
    await tester.tap(find.byKey(const Key('tab_write_handoff')));
    await tester.pumpAndSettle();
    Switch incident() => tester.widget<Switch>(find.byKey(const Key('incident_switch')));
    expect(incident().value, isFalse);
    await tester.tap(find.text('Something important happened'));
    await tester.pump();
    expect(incident().value, isTrue);
    await tester.tap(find.text('Incident'));
    await tester.pump();
    expect(incident().value, isFalse);
  });

  testWidgets('Manager: All · n / Not received · n, the red card with "nobody confirmed in 37 min"', (tester) async {
    final cloud = FakeCloud(myName: 'Marta', myRole: 'manager');
    cloud.addHandoff(author: 'Luis', from: 'afternoon', to: 'night', receivedBy: 'Ana');
    cloud.addHandoff(status: 'not_received', minutes: 37, incident: true, pending: ['a', 'b']);
    cloud.addHandoff(byMe: true, from: 'morning', to: 'afternoon', receivedBy: 'Luis');
    await pumpApp(tester, cloud);
    expect(find.text('All · 3'), findsOneWidget);
    expect(find.text('Not received · 1'), findsOneWidget);

    await tester.tap(find.byKey(const Key('filter_not_received')));
    await tester.pumpAndSettle();
    expect(find.text('Not received'), findsOneWidget);
    expect(find.textContaining('nobody confirmed in 37 min'), findsOneWidget);
    expect(find.textContaining('Received by'), findsNothing);
  });

  testWidgets('No connection: banner with Retry, nothing queued; Retry loads', (tester) async {
    final cloud = FakeCloud()..offline = true;
    await pumpApp(tester, cloud);
    expect(find.text('No connection'), findsOneWidget);
    expect(find.text('Handoffs need internet to send and confirm.'), findsOneWidget);
    cloud.offline = false;
    cloud.addHandoff();
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('No connection'), findsNothing);
    expect(find.text('Your shift starts · Morning'), findsOneWidget);

    // Open items too.
    cloud.offline = true;
    await tester.tap(find.byKey(const Key('tab_items')));
    await tester.pumpAndSettle();
    expect(find.text('No connection'), findsOneWidget);
  });

  testWidgets('Open items: carried chip, tick to close → "Closed by Luis"', (tester) async {
    final cloud = FakeCloud();
    cloud.addHandoff(pending: ['Fix the receipt printer']);
    cloud.items.first['carried'] = 1;
    await pumpApp(tester, cloud);
    await tester.tap(find.byKey(const Key('tab_items')));
    await tester.pumpAndSettle();
    expect(find.text('Fix the receipt printer'), findsOneWidget);
    expect(find.text('Night → Morning · Ana'), findsOneWidget);
    expect(find.text('2nd shift'), findsOneWidget);
    await tester.tap(find.byKey(Key('item_${cloud.items.first['id']}')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Closed by Luis'), findsOneWidget);
    expect(find.text('2nd shift'), findsNothing);
  });

  testWidgets('Detail: incident box, pending items, Received; the author sees no Received button', (tester) async {
    final cloud = FakeCloud();
    final h = cloud.addHandoff(incident: true, pending: ['Call the freezer tech back']);
    await pumpApp(tester, cloud);
    await tester.tap(find.byKey(const Key('for_you_card')));
    await tester.pumpAndSettle();
    expect(find.text('Handoff'), findsOneWidget);
    expect(find.text('Incident: Freezer 2 alarm went off at 3:10.'), findsOneWidget);
    expect(find.text('Pending · 1 open'), findsOneWidget);
    expect(find.byKey(const Key('detail_receive')), findsOneWidget);
    await tester.tap(find.byKey(Key('pending_${cloud.items.first['id']}')));
    await tester.pumpAndSettle();
    expect(find.text('Pending · 0 open'), findsOneWidget);
    await tester.tap(find.byKey(const Key('detail_receive')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Received by you'), findsOneWidget);
    expect(h['status'], 'received');

    // My own handoff: no button.
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    final mine = cloud.addHandoff(byMe: true);
    // The 5-second refresh brings it in.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('handoff_${mine['id']}')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail_receive')), findsNothing);
  });

  testWidgets('Tapping a notification opens that handoff', (tester) async {
    final cloud = FakeCloud();
    final h = cloud.addHandoff(note: 'Milk delivery came short.');
    final push = FakePush();
    final analytics = RecordingAnalytics();
    await pumpApp(tester, cloud, push: push, analytics: analytics);
    push.opened!({'open': 'handoff', 'id': h['id'] as String, 'kind': 'new_handoff'});
    await tester.pumpAndSettle();
    expect(find.text('Handoff'), findsOneWidget);
    expect(find.text('Milk delivery came short.'), findsOneWidget);
    expect(analytics.events.last.$1, Events.pushOpened);
    expect(analytics.events.last.$2, {'kind': 'new_handoff'});
  });

  testWidgets('A notification tap that launched the app opens that handoff too', (tester) async {
    final cloud = FakeCloud();
    final h = cloud.addHandoff(note: 'Milk delivery came short.');
    final push = FakePush(launchedFrom: {'open': 'handoff', 'id': h['id'] as String, 'kind': 'overdue'});
    await pumpApp(tester, cloud, push: push);
    await tester.pumpAndSettle();
    expect(find.text('Handoff'), findsOneWidget);
    expect(find.text('Milk delivery came short.'), findsOneWidget);
  });

  testWidgets('Long-press the business name: test crash', (tester) async {
    final cloud = FakeCloud();
    final diagnostics = FakeDiagnostics();
    await pumpApp(tester, cloud, diagnostics: diagnostics);
    await tester.longPress(find.byKey(const Key('business_name')));
    expect(diagnostics.crashes, 1);
  });
}
