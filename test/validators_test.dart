import 'package:flutter_test/flutter_test.dart';
import 'package:streakup/utils/validators.dart';

void main() {
  group('validateName', () {
    test('empty or only spaces is rejected', () {
      expect(validateName(null), isNotNull);
      expect(validateName(''), isNotNull);
      expect(validateName('   '), isNotNull);
    });

    test('trims before checking', () {
      expect(validateName('  Rahim  '), isNull);
      // 50 letters plus spaces around is still valid after trim.
      expect(validateName('  ${'a' * maxNameLength}  '), isNull);
    });

    test('over-long name is rejected', () {
      expect(validateName('a' * (maxNameLength + 1)), isNotNull);
    });
  });

  group('validateUsername', () {
    test('empty is rejected', () {
      expect(validateUsername(null), isNotNull);
      expect(validateUsername('  '), isNotNull);
    });

    test('valid usernames', () {
      expect(validateUsername('abc'), isNull);
      expect(validateUsername('user_01'), isNull);
      expect(validateUsername('a' * maxUsernameLength), isNull);
    });

    test('length must be 3-15', () {
      expect(validateUsername('ab'), isNotNull);
      expect(validateUsername('a' * (maxUsernameLength + 1)), isNotNull);
    });

    test('only a-z, 0-9 and _ are allowed', () {
      expect(validateUsername('john.doe'), isNotNull);
      expect(validateUsername('john doe'), isNotNull);
      expect(validateUsername('john-doe'), isNotNull);
      expect(validateUsername('jöhn'), isNotNull);
    });

    test('is trimmed and lowercased', () {
      expect(validateUsername('  JohnDoe  '), isNull);
      expect(normalizeUsername('  JohnDoe  '), 'johndoe');
    });
  });

  group('validateEmail', () {
    test('empty is rejected', () {
      expect(validateEmail(null), isNotNull);
      expect(validateEmail('   '), isNotNull);
    });

    test('valid email, trimmed', () {
      expect(validateEmail('test@example.com'), isNull);
      expect(validateEmail('  test@example.com  '), isNull);
    });

    test('invalid emails are rejected', () {
      expect(validateEmail('test'), isNotNull);
      expect(validateEmail('test@'), isNotNull);
      expect(validateEmail('test@example'), isNotNull);
      expect(validateEmail('@example.com'), isNotNull);
      expect(validateEmail('te st@example.com'), isNotNull);
    });

    test('over-long email is rejected', () {
      final longEmail = '${'a' * maxEmailLength}@example.com';
      expect(validateEmail(longEmail), isNotNull);
    });
  });

  group('validatePassword', () {
    test('empty is rejected', () {
      expect(validatePassword(null), isNotNull);
      expect(validatePassword(''), isNotNull);
    });

    test('short password is rejected', () {
      expect(validatePassword('12345'), isNotNull);
      expect(validatePassword('123456'), isNull);
    });

    test('leading or trailing space is rejected, not trimmed', () {
      const message = 'Password cannot start or end with a space.';
      expect(validatePassword(' secret123'), message);
      expect(validatePassword('secret123 '), message);
      expect(validatePassword('      '), message);
    });

    test('a space in the middle is allowed', () {
      expect(validatePassword('my secret'), isNull);
    });

    test('over-long password is rejected', () {
      expect(validatePassword('a' * maxPasswordLength), isNull);
      expect(validatePassword('a' * (maxPasswordLength + 1)), isNotNull);
    });
  });

  group('validateHabitName', () {
    test('empty or only spaces is rejected', () {
      expect(validateHabitName(null), isNotNull);
      expect(validateHabitName('   '), isNotNull);
    });

    test('trims before checking', () {
      expect(validateHabitName('  Drink water  '), isNull);
      expect(validateHabitName('  ${'a' * maxHabitNameLength}  '), isNull);
    });

    test('over 40 characters is rejected', () {
      expect(validateHabitName('a' * (maxHabitNameLength + 1)), isNotNull);
    });
  });
}
