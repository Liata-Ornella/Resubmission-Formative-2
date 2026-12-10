import 'package:flutter_test/flutter_test.dart';
import 'package:incident_report/core/validators.dart';

void main() {
  group('Validators.email', () {
    test('rejects empty and malformed addresses', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('student'), isNotNull);
      expect(Validators.email('student@alu'), isNotNull);
      expect(Validators.email('a b@alu.edu'), isNotNull);
    });

    test('accepts a normal address (with surrounding spaces)', () {
      expect(Validators.email('  l.sifa@alustudent.com '), isNull);
    });
  });

  group('Validators.newPassword', () {
    test('requires 8+ characters with a letter and a number', () {
      expect(Validators.newPassword('abc12'), isNotNull);
      expect(Validators.newPassword('abcdefgh'), isNotNull);
      expect(Validators.newPassword('12345678'), isNotNull);
      expect(Validators.newPassword('campus2026'), isNull);
    });
  });

  test('confirmPassword compares with the original field', () {
    final validator = Validators.confirmPassword(() => 'campus2026');
    expect(validator(''), isNotNull);
    expect(validator('campus2025'), 'Passwords do not match');
    expect(validator('campus2026'), isNull);
  });

  group('incident fields', () {
    test('title must be 5-100 characters after trimming', () {
      expect(Validators.incidentTitle('   '), isNotNull);
      expect(Validators.incidentTitle('Leak'), isNotNull);
      expect(Validators.incidentTitle('Water leak'), isNull);
      expect(Validators.incidentTitle('x' * 101), isNotNull);
    });

    test('description needs enough detail', () {
      expect(Validators.description('Too short'), isNotNull);
      expect(Validators.description('Water is leaking near the stairs.'), isNull);
      expect(Validators.description('x' * 2001), isNotNull);
    });

    test('location is required', () {
      expect(Validators.location(''), isNotNull);
      expect(Validators.location('Library, 2nd floor'), isNull);
    });

    test('staff note is optional but limited to 500 characters', () {
      expect(Validators.staffNote(null), isNull);
      expect(Validators.staffNote(''), isNull);
      expect(Validators.staffNote('x' * 501), isNotNull);
    });
  });
}
