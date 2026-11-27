import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/shift.dart';
import 'package:handbaton_app/features/handoffs/handoff_draft.dart';

void main() {
  test('first time: Night → Morning, empty, not valid until there is a note', () {
    final d = HandoffDraft();
    expect(d.from, Shift.night);
    expect(d.to, Shift.morning);
    expect(d.isValid, isFalse);
    d.note = 'Freezer 2 alarm went off at 3:10.';
    expect(d.isValid, isTrue);
  });

  test('each draft has its own id, the same for every Send of it', () {
    final d = HandoffDraft();
    expect(d.id, matches(RegExp(r'^[A-Za-z0-9-]{8,64}$')));
    expect(d.id, isNot(HandoffDraft().id));
  });

  test('the note is 1–500 characters, trimmed', () {
    final d = HandoffDraft(note: '   ');
    expect(d.noteOk, isFalse);
    d.note = '  Reset the freezer.  ';
    expect(d.cleanNote, 'Reset the freezer.');
    d.note = 'x' * 500;
    expect(d.noteOk, isTrue);
    d.note = 'x' * 501;
    expect(d.noteOk, isFalse);
    expect(d.isValid, isFalse);
  });

  test('From must differ from To', () {
    final d = HandoffDraft(note: 'ok', from: Shift.morning, to: Shift.morning);
    expect(d.shiftsOk, isFalse);
    expect(d.isValid, isFalse);
    d.to = Shift.afternoon;
    expect(d.isValid, isTrue);
  });

  test('pending items: empty rows dropped, spaces collapsed, up to 10 of 1–80', () {
    final d = HandoffDraft(note: 'ok', items: ['Call the  freezer tech back ', '', '  ', 'Milk delivery']);
    expect(d.cleanItems, ['Call the freezer tech back', 'Milk delivery']);
    expect(d.isValid, isTrue);
    d.items
      ..clear()
      ..addAll(List.generate(10, (i) => 'Item $i'));
    expect(d.canAddItem, isFalse);
    expect(d.isValid, isTrue);
    d.items.add('Item 10');
    expect(d.itemsOk, isFalse);
    expect(d.isValid, isFalse);
    d.items
      ..clear()
      ..add('x' * 81);
    expect(d.itemsOk, isFalse);
  });
}
