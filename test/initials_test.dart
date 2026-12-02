import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/initials.dart';

void main() {
  group('initialsOf', () {
    test('two words give first and last initial', () {
      expect(initialsOf('Jannat Ferdous'), 'JF');
    });

    test('three words use first and last word', () {
      expect(initialsOf('ada king lovelace'), 'AL');
    });

    test('one word gives one letter', () {
      expect(initialsOf('rahim'), 'R');
    });

    test('extra spaces are ignored', () {
      expect(initialsOf('   sara   khan  '), 'SK');
    });

    test('empty or blank name gives a question mark', () {
      expect(initialsOf(''), '?');
      expect(initialsOf('   '), '?');
    });
  });
}
