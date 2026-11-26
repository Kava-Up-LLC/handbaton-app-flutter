import 'package:flutter_test/flutter_test.dart';
import 'package:handbaton_app/core/business_code.dart';

void main() {
  test('normalize ignores case, spaces and punctuation, keeps 6', () {
    expect(BusinessCode.normalize('k4m 7tr'), 'K4M7TR');
    expect(BusinessCode.normalize(' K4M-7TR '), 'K4M7TR');
    expect(BusinessCode.normalize('k4m7trxyz'), 'K4M7TR');
    expect(BusinessCode.normalize(''), '');
  });

  test('complete only with 6 characters', () {
    expect(BusinessCode.isComplete('k4m 7t'), isFalse);
    expect(BusinessCode.isComplete('k4m 7tr'), isTrue);
  });

  test('format as "K4M 7TR"', () {
    expect(BusinessCode.format('k4m7tr'), 'K4M 7TR');
    expect(BusinessCode.format('K4'), 'K4');
    expect(BusinessCode.format('K4M7'), 'K4M 7');
  });

  test('the alphabet has no 0/O/1/I/L', () {
    for (final c in ['0', 'O', '1', 'I', 'L']) {
      expect(BusinessCode.alphabet.contains(c), isFalse, reason: c);
    }
    expect(BusinessCode.alphabet.length, 31);
  });
}
