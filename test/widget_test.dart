import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cvu_mobile_app/main.dart';
import 'package:cvu_mobile_app/src/portal.dart';
import 'package:cvu_mobile_app/src/style.dart';
import 'package:cvu_mobile_app/src/model.dart';
import 'package:cvu_mobile_app/src/api.dart';

bool hasAssignment = false;
String? journalAnswer;

final mockClient = MockClient((request) async {
  final url = request.url.toString();
  if (url.contains('/mobile/cvu/session')) {
    return http.Response(
      '{"csrf":"test-csrf-token"}',
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  if (url.contains('/mobile/cvu/login') ||
      url.contains('/mobile/cvu/register')) {
    return http.Response(
      '{"signed_in":true,"email_verified":true,"csrf":"test-csrf-token"}',
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  if (url.contains('/mobile/cvu/confirm')) {
    final body = request;
    final studentId = body.bodyFields['student_id'] ?? '';
    final success = !studentId.endsWith('0000');
    return http.Response(
      '{"success":$success,"csrf":"test-csrf-token"}',
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  if (url.contains('/mobile/cvu/profile')) {
    return http.Response(
      '{"name":"Test Student","email":"student@example.com","student_id":"2023-2636","course":"BS Information Technology","year_level":"3rd Year","organization":null,"xp":0,"updated_at":"2026-08-20T00:00:00Z","two_factor":false,"email_verified":true}',
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  if (url.contains('/mobile/cvu/records')) {
    return http.Response(
      jsonEncode({
        'name': 'Test Student',
        'student_id_confirmed': true,
        'records': hasAssignment
            ? [
                {
                  'id': 2,
                  'number': 'CVU-002',
                  'offense': 'Second violation',
                  'status': 'active',
                },
                {
                  'id': 1,
                  'number': 'CVU-001',
                  'offense': 'First violation',
                  'status': 'active',
                  'required_minutes': 120,
                  'modules': [
                    {
                      'module': 1,
                      'title': 'Pre-program expectation',
                      'unlocked': true,
                      'answer': journalAnswer,
                      'status': journalAnswer == null ? null : 'pending',
                    },
                  ],
                },
              ]
            : [],
      }),
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  if (url.contains('/mobile/cvu/journal')) {
    final payload = jsonDecode(request.body) as Map<String, dynamic>;
    expect(payload['assignment_id'], 1);
    expect(payload['module'], 1);
    journalAnswer = payload['answer'] as String;
    return http.Response('{"message":"Journal sent for review."}', 200);
  }
  if (url.contains('/mobile/cvu/events')) {
    return http.Response(
      '{"events":[]}',
      200,
      headers: {'set-cookie': 'session=test;'},
    );
  }
  return http.Response('{"message":"Not found"}', 404);
});

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    hasAssignment = false;
    journalAnswer = null;
    api.setClient(mockClient);
  });

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Future<void> verify(WidgetTester tester) async {
    await tester.pumpWidget(const CvuApp());
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'sample123');
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Log in'));
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
  }

  testWidgets('Login follows verification into dashboard', (tester) async {
    await verify(tester);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Test Student'), findsOneWidget);
  });

  testWidgets('Login shows portal', (tester) async {
    await verify(tester);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.byType(Portal), findsOneWidget);
  });

  testWidgets('All portal screens reflow at 320px and enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: cvuTheme,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.4)),
          child: child!,
        ),
        home: Portal(studentId: '2023-2636', state: AppState()),
      ),
    );
    for (var i = 0; i < pages.length; i++) {
      if (i > 0) {
        await tester.tap(find.byTooltip('Open navigation'));
        await tester.pumpAndSettle();
        await tapVisible(tester, find.text(pages[i].toUpperCase()));
      }
      for (var scroll = 0; scroll < 5; scroll++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: pages[i]);
      }
    }
  });

  testWidgets('Journal requires tasks hours and reflection; submits pending', (
    tester,
  ) async {
    hasAssignment = true;
    final state = AppState()..reload();
    await tester.pumpWidget(
      MaterialApp(
        theme: cvuTheme,
        home: Portal(studentId: '2023-2636', state: state),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('DUTY JOURNAL'));
    await tapVisible(tester, find.text('Answer Now'));
    await tapVisible(tester, find.text('Submit for supervisor verification'));
    expect(find.text('Describe your completed tasks'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Organized laboratory equipment',
    );
    await tester.enterText(find.byType(TextFormField).at(1), '2');
    await tester.enterText(
      find.byType(TextFormField).at(2),
      'I learned to take responsibility for shared spaces.',
    );
    await tapVisible(tester, find.text('Submit for supervisor verification'));
    expect(find.text('Awaiting supervisor verification'), findsOneWidget);
    expect(find.text('View submission'), findsOneWidget);
    expect(journalAnswer, contains('Organized laboratory equipment'));
    expect(journalAnswer, contains('Reported hours: 2'));

    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('VIOLATIONS'));
    expect(state.records?.records, hasLength(2));
    expect(find.text('CVU-001'), findsOneWidget);
    expect(find.text('View Full Record'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('CVU-002'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('LOCKED'), findsOneWidget);
  });

  testWidgets(
    'Unsupported camera does not record attendance or unlock time-out',
    (tester) async {
      hasAssignment = true;
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cvu/device'),
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          const MethodChannel('cvu/device'),
          null,
        ),
      );
      final state = AppState()..reload();
      await tester.pumpWidget(
        MaterialApp(
          theme: cvuTheme,
          home: Portal(studentId: '2023-2636', state: state),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Open navigation'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('COMMUNITY SERVICE'));
      final timeIn = find.widgetWithText(FilledButton, 'Time in');
      final timeOut = find.widgetWithText(FilledButton, 'Time out');
      expect(tester.widget<FilledButton>(timeIn).onPressed, isNotNull);
      await tester.tap(timeIn);
      await tester.pumpAndSettle();
      expect(
        find.text('Live attendance capture is available on Android.'),
        findsOneWidget,
      );
      expect(calls, isEmpty);
      expect(tester.widget<FilledButton>(timeOut).onPressed, isNull);
      expect(state.records?.records, hasLength(2));
      expect(state.records!.records!.first.attendance, isEmpty);
    },
  );
  testWidgets('Authentication scrolls at 320px with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpWidget(const CvuApp());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Sign up'));
    await tester.drag(
      find.byType(SingleChildScrollView).first,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapVisible(tester, find.text('Create Account'));
    expect(find.text('Email is required'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
