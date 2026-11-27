import 'package:uuid/uuid.dart';

import '../../core/shift.dart';

/// The handoff being written (pure Dart, spec §2 rule 5): From ≠ To, a note of 1–500 characters,
/// up to 10 pending items of 1–80 characters (empty rows are dropped), and the Incident switch.
class HandoffDraft {
  HandoffDraft({
    this.from = Shift.night,
    this.to = Shift.morning,
    this.note = '',
    List<String>? items,
    this.incident = false,
    String? id,
  }) : items = items ?? [],
       id = id ?? const Uuid().v4();

  static const maxNote = 500;
  static const maxItems = 10;
  static const maxItem = 80;

  /// Made on the phone once per draft and sent with every Send: if a Send timed out after the cloud saved
  /// it, sending again returns that same handoff instead of a second one.
  final String id;

  Shift from;
  Shift to;
  String note;
  final List<String> items;
  bool incident;

  String get cleanNote => note.trim();

  /// The rows with text, trimmed and with inner runs of spaces collapsed.
  List<String> get cleanItems => [
    for (final i in items)
      if (i.trim().isNotEmpty) i.trim().replaceAll(RegExp(r'\s+'), ' '),
  ];

  bool get shiftsOk => from != to;
  bool get noteOk => cleanNote.isNotEmpty && cleanNote.length <= maxNote;
  bool get itemsOk => cleanItems.length <= maxItems && cleanItems.every((i) => i.length <= maxItem);
  bool get canAddItem => items.length < maxItems;

  bool get isValid => shiftsOk && noteOk && itemsOk;
}
