import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cvu_mobile_app/main.dart';
import 'package:cvu_mobile_app/src/portal.dart';
import 'package:cvu_mobile_app/src/style.dart';

void main() {
  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder.first);
    await tester.tap(finder.first);
    await tester.pumpAndSettle();
  }

  Future<void> verify(WidgetTester tester, {bool active = true}) async {
    await tester.pumpWidget(const CvuApp());
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'sample123');
    await tapVisible(tester, find.text('Log in'));
    await tester.enterText(
      find.byType(TextFormField).first,
      active ? '2023-2636' : '2023-0000',
    );
    await tapVisible(tester, find.text('Send Verification Code'));
    await tester.enterText(find.byType(TextFormField).at(1), '0000');
    await tapVisible(tester, find.text('Verify'));
    expect(find.text('Invalid verification code'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(1), '8888');
    await tapVisible(tester, find.text('Verify'));
    expect(find.textContaining('successfully linked.'), findsOneWidget);
    await tapVisible(tester, find.text('Next'));
  }

  testWidgets('Active record follows verification into dashboard', (
    tester,
  ) async {
    await verify(tester);
    expect(find.text('Active Record Found'), findsOneWidget);
    await tapVisible(tester, find.text('Go to Dashboard'));
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Franco Fernandez'), findsOneWidget);
  });

  testWidgets('No record returns to login', (tester) async {
    await verify(tester, active: false);
    expect(find.text('No Record Found'), findsOneWidget);
    await tapVisible(tester, find.text('Back to Homepage'));
    expect(find.text('Log in'), findsOneWidget);
    expect(find.byType(Portal), findsNothing);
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
        home: const Portal(studentId: '2023-2636'),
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
    await tester.pumpWidget(
      MaterialApp(
        theme: cvuTheme,
        home: const Portal(studentId: '2023-2636'),
      ),
    );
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
  });

  testWidgets(
    'Unsupported camera does not record attendance or unlock time-out',
    (tester) async {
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
      await tester.pumpWidget(
        MaterialApp(
          theme: cvuTheme,
          home: const Portal(studentId: '2023-2636'),
        ),
      );
      await tester.tap(find.byTooltip('Open navigation'));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('COMMUNITY SERVICE'));
      final timeout = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Time out'),
      );
      expect(timeout.onPressed, isNull);
      await tapVisible(tester, find.text('Time in'));
      expect(find.textContaining('Time-in captured.'), findsNothing);
      expect(tester.takeException(), isNull);
      // Host tests are Windows; the UI correctly reports Android-only capture.
      expect(calls, isEmpty);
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
