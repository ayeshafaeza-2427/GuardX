import 'package:flutter_test/flutter_test.dart';
import 'package:safesphere_ai/utils/formatters.dart';
import 'package:safesphere_ai/utils/validators.dart';

void main() {
  group('Formatters Tests', () {
    test('safeInitials handles normal, single, and empty names', () {
      expect(Formatters.safeInitials('Ayesha Khan'), equals('AK'));
      expect(Formatters.safeInitials('Fatima'), equals('F'));
      expect(Formatters.safeInitials(''), equals('?'));
      expect(Formatters.safeInitials('   '), equals('?'));
    });

    test('safeShortId handles long, short, and empty IDs without throwing', () {
      expect(Formatters.safeShortId('evt_123456789'), equals('evt_12'));
      expect(Formatters.safeShortId('abc'), equals('abc'));
      expect(Formatters.safeShortId(''), equals('N/A'));
    });

    test('formatDuration formats positive and negative durations', () {
      expect(Formatters.formatDuration(const Duration(minutes: 5, seconds: 30)),
          equals('05:30'));
      expect(
          Formatters.formatDuration(
              const Duration(hours: 1, minutes: 2, seconds: 3)),
          equals('01:02:03'));
      expect(Formatters.formatDuration(const Duration(seconds: -10)),
          equals('00:00'));
    });

    test('getTimeOfDayGreeting returns valid time-appropriate greeting', () {
      final greeting = Formatters.getTimeOfDayGreeting();
      expect(
        greeting == 'Good morning' ||
            greeting == 'Good afternoon' ||
            greeting == 'Good evening' ||
            greeting == 'Good night',
        isTrue,
      );
    });
  });

  group('Validators Tests', () {
    test('validateEmail validates valid and invalid emails', () {
      expect(Validators.validateEmail('user@test.com'), isNull);
      expect(Validators.validateEmail(''), isNotNull);
      expect(Validators.validateEmail('invalid_email'), isNotNull);
    });

    test('validatePhone validates valid and invalid phone numbers', () {
      expect(Validators.validatePhone('+91 9876543210'), isNull);
      expect(Validators.validatePhone('9876543210'), isNull);
      expect(Validators.validatePhone('123'), isNotNull);
      expect(Validators.validatePhone(''), isNotNull);
    });

    test('validatePositiveInteger validates positive integers', () {
      expect(Validators.validatePositiveInteger('15', 'Duration'), isNull);
      expect(Validators.validatePositiveInteger('-5', 'Duration'), isNotNull);
      expect(Validators.validatePositiveInteger('abc', 'Duration'), isNotNull);
      expect(Validators.validatePositiveInteger('0', 'Duration'), isNotNull);
    });

    test('validateDurationMinutes bounds validation', () {
      expect(Validators.validateDurationMinutes(30), isNull);
      expect(Validators.validateDurationMinutes(0), isNotNull);
      expect(Validators.validateDurationMinutes(2000), isNotNull);
    });
  });
}
