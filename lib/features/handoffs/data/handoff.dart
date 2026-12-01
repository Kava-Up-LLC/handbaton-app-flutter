import '../../../core/shift.dart';

enum HandoffStatus { received, waiting, notReceived }

/// A pending item, as the cloud sends it (spec §6 `Item`).
class PendingItem {
  const PendingItem({
    required this.id,
    required this.text,
    required this.handoffId,
    required this.from,
    required this.to,
    required this.authorName,
    required this.carried,
    this.closedByName,
    this.closedAt,
  });

  factory PendingItem.fromJson(Map<String, dynamic> j) => PendingItem(
    id: j['id'] as String,
    text: j['text'] as String,
    handoffId: j['handoff_id'] as String,
    from: Shift.parse(j['from_shift'] as String?),
    to: Shift.parse(j['to_shift'] as String?),
    authorName: j['author_name'] as String? ?? '',
    carried: (j['carried'] as num?)?.toInt() ?? 0,
    closedByName: j['closed_by_name'] as String?,
    closedAt: _date(j['closed_at']),
  );

  final String id;
  final String text;
  final String handoffId;
  final Shift from;
  final Shift to;
  final String authorName;

  /// How many handoffs were written after the one it came from (0 = this shift).
  final int carried;
  final String? closedByName;
  final DateTime? closedAt;

  bool get closed => closedAt != null;

  /// "2nd shift", "3rd shift"… for items older than this shift; null for this shift.
  String? get carriedLabel => carried <= 0 ? null : '${ordinal(carried + 1)} shift';

  PendingItem closedBy(String name, DateTime at) => PendingItem(
    id: id,
    text: text,
    handoffId: handoffId,
    from: from,
    to: to,
    authorName: authorName,
    carried: carried,
    closedByName: name,
    closedAt: at,
  );
}

/// "2nd", "3rd", "4th", "11th", "21st"…
String ordinal(int n) {
  final mod100 = n % 100;
  if (mod100 >= 11 && mod100 <= 13) return '${n}th';
  return switch (n % 10) {
    1 => '${n}st',
    2 => '${n}nd',
    3 => '${n}rd',
    _ => '${n}th',
  };
}

/// A handoff, as the cloud sends it (spec §6 `Handoff`). Status comes from the database clock.
class Handoff {
  const Handoff({
    required this.id,
    required this.from,
    required this.to,
    required this.note,
    required this.incident,
    required this.authorName,
    required this.byMe,
    required this.createdAt,
    required this.status,
    required this.minutesWaiting,
    required this.itemsOpen,
    this.receivedByName,
    this.receivedByMe = false,
    this.receivedAt,
    this.items = const [],
    this.sentTo,
  });

  factory Handoff.fromJson(Map<String, dynamic> j) => Handoff(
    id: j['id'] as String,
    from: Shift.parse(j['from_shift'] as String?),
    to: Shift.parse(j['to_shift'] as String?),
    note: j['note'] as String? ?? '',
    incident: j['incident'] == true,
    authorName: j['author_name'] as String? ?? '',
    byMe: j['by_me'] == true,
    createdAt: _date(j['created_at']) ?? DateTime.now(),
    status: switch (j['status']) {
      'received' => HandoffStatus.received,
      'not_received' => HandoffStatus.notReceived,
      _ => HandoffStatus.waiting,
    },
    minutesWaiting: (j['minutes_waiting'] as num?)?.toInt() ?? 0,
    itemsOpen: (j['items_open'] as num?)?.toInt() ?? 0,
    receivedByName: j['received_by_name'] as String?,
    receivedByMe: j['received_by_me'] == true,
    receivedAt: _date(j['received_at']),
    items: [
      for (final i in (j['items'] as List?) ?? const []) PendingItem.fromJson(Map<String, dynamic>.from(i as Map)),
    ],
    sentTo: (j['sent_to'] as num?)?.toInt(),
  );

  final String id;

  /// Only on a handoff I just sent: how many other people are in the business ("Sent to 4 people").
  final int? sentTo;
  final Shift from;
  final Shift to;
  final String note;
  final bool incident;
  final String authorName;
  final bool byMe;
  final DateTime createdAt;
  final HandoffStatus status;
  final int minutesWaiting;
  final int itemsOpen;
  final String? receivedByName;
  final bool receivedByMe;
  final DateTime? receivedAt;

  /// Only on `get`.
  final List<PendingItem> items;

  bool get received => status == HandoffStatus.received;
  bool get notReceived => status == HandoffStatus.notReceived;

  /// The author never confirms their own handoff, and a handoff is confirmed once (spec §2 rule 6).
  bool get canReceive => !byMe && !received;

  String get author => byMe ? 'you' : authorName;
  String get receiver => receivedByMe ? 'you' : (receivedByName ?? '');
}

DateTime? _date(Object? v) => v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;
