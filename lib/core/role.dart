/// The two roles (spec §2 rule 3).
enum Role {
  staff('Staff', 'Writes and receives handoffs'),
  manager('Manager', 'Also sees every handoff');

  const Role(this.label, this.description);

  final String label;
  final String description;

  /// The name the cloud uses ('staff' / 'manager').
  String get key => name;

  static Role parse(String? v) => v == 'manager' ? Role.manager : Role.staff;
}
