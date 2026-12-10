import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incident_report/models/app_user.dart';
import 'package:incident_report/models/incident.dart';

void main() {
  group('Incident.fromMap', () {
    test('reads a complete document', () {
      final created = DateTime(2026, 11, 20, 9, 30);
      final incident = Incident.fromMap('abcdef123456', {
        'title': 'Broken light',
        'description': 'The light in parking lot B is broken.',
        'category': 'Infrastructure',
        'location': 'Parking lot B',
        'status': 'in progress',
        'priority': 'high',
        'reportedBy': 'uid-1',
        'reporterName': 'Ornella',
        'isAnonymous': false,
        'imageUrl': 'https://res.cloudinary.com/demo/image.jpg',
        'createdAt': Timestamp.fromDate(created),
      });

      expect(incident.status, IncidentStatus.inProgress);
      expect(incident.priority, IncidentPriority.high);
      expect(incident.hasPhoto, isTrue);
      expect(incident.isOpen, isTrue);
      expect(incident.createdAt, created);
      expect(incident.reference, 'ABCDEF');
    });

    test('uses safe defaults for old or incomplete documents', () {
      final incident = Incident.fromMap('id1', {'status': 'unknown-value'});

      expect(incident.title, 'Untitled incident');
      expect(incident.location, 'Not specified');
      expect(incident.status, IncidentStatus.submitted);
      expect(incident.priority, IncidentPriority.medium);
      expect(incident.imageUrl, isNull);
      expect(incident.isAnonymous, isFalse);
      expect(incident.createdAt, isNull);
    });

    test('anonymous reports hide the reporter name', () {
      final incident = Incident.fromMap('id2', {
        'reporterName': 'Ornella',
        'isAnonymous': true,
      });
      expect(incident.displayReporter, 'Anonymous student');
    });

    test('resolved incidents are not open', () {
      final incident = Incident.fromMap('id3', {'status': 'resolved'});
      expect(incident.isOpen, isFalse);
    });
  });

  test('status values stay compatible with existing Firestore data', () {
    expect(
      IncidentStatus.values.map((s) => s.value),
      ['submitted', 'under review', 'in progress', 'resolved'],
    );
  });

  group('AppUser', () {
    test('parses roles and rejects unknown ones', () {
      expect(AppUser.parseRole('staff'), UserRole.staff);
      expect(AppUser.parseRole('student'), UserRole.student);
      expect(AppUser.parseRole('admin'), UserRole.unknown);
      expect(AppUser.parseRole(null), UserRole.unknown);
    });

    test('firstName uses the first word of the full name', () {
      final user = AppUser.fromMap('u1', {
        'fullName': 'Liata Sifa Ornella',
        'role': 'student',
      });
      expect(user.firstName, 'Liata');
      expect(user.isStudent, isTrue);
    });
  });
}
