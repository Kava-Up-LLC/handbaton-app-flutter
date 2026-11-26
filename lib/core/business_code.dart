/// The 6-character business code (spec §2 rule 2): no 0/O/1/I/L, shown as `K4M 7TR`.
abstract final class BusinessCode {
  static const length = 6;
  static const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  /// "k4m 7tr" → "K4M7TR". Anything that isn't a letter or digit goes; at most 6 characters.
  static String normalize(String input) {
    final clean = input.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    return clean.length > length ? clean.substring(0, length) : clean;
  }

  static bool isComplete(String code) => normalize(code).length == length;

  /// "K4M7TR" → "K4M 7TR".
  static String format(String code) {
    final c = normalize(code);
    return c.length <= 3 ? c : '${c.substring(0, 3)} ${c.substring(3)}';
  }
}
