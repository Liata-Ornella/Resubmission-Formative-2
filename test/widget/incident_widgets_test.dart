import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incident_report/models/incident.dart';
import 'package:incident_report/widgets/common_widgets.dart';
import 'package:incident_report/widgets/incident_card.dart';
import 'package:incident_report/widgets/status_widgets.dart';

Incident _incident({bool anonymous = false, String priority = 'medium'}) {
  return Incident.fromMap('abcdef123456', {
    'title': 'Broken window',
    'category': 'Safety',
    'location': 'Block C',
    'status': 'under review',
    'priority': priority,
    'reporterName': 'Ornella',
    'isAnonymous': anonymous,
  });
}

Widget _wrap(Widget child) =>
    MaterialApp(home: Scaffold(body: SingleChildScrollView(child: child)));

void main() {
  testWidgets('StatusChip shows the human-readable label', (tester) async {
    await tester.pumpWidget(_wrap(const StatusChip(status: IncidentStatus.inProgress)));
    expect(find.text('In progress'), findsOneWidget);
  });

  testWidgets('staff card shows reporter, reference and priority', (tester) async {
    await tester.pumpWidget(_wrap(IncidentCard(incident: _incident(), isStaff: true)));

    expect(find.text('Broken window'), findsOneWidget);
    expect(find.text('Safety • Block C'), findsOneWidget);
    expect(find.text('Reporter: Ornella'), findsOneWidget);
    expect(find.text('Under review'), findsOneWidget);
    expect(find.text('Medium priority'), findsOneWidget);
    expect(find.textContaining('#ABCDEF'), findsOneWidget);
  });

  testWidgets('anonymous reports never show the name to staff', (tester) async {
    await tester.pumpWidget(
      _wrap(IncidentCard(incident: _incident(anonymous: true), isStaff: true)),
    );
    expect(find.text('Reporter: Anonymous student'), findsOneWidget);
    expect(find.textContaining('Ornella'), findsNothing);
  });

  testWidgets('student card hides reporter and normal priority', (tester) async {
    await tester.pumpWidget(_wrap(IncidentCard(incident: _incident(), isStaff: false)));
    expect(find.textContaining('Reporter:'), findsNothing);
    expect(find.text('Medium priority'), findsNothing);
  });

  testWidgets('EmptyState action button calls back', (tester) async {
    var tapped = false;
    await tester.pumpWidget(_wrap(EmptyState(
      title: 'Nothing here',
      actionLabel: 'Clear filters',
      onAction: () => tapped = true,
    )));
    await tester.tap(find.text('Clear filters'));
    expect(tapped, isTrue);
  });
}
