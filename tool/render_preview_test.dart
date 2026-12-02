import 'dart:io';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cvu_mobile_app/main.dart';
import 'package:cvu_mobile_app/src/portal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final entry in {
      'Montserrat': 'Montserrat.ttf',
      'Roboto': 'roboto-regular.ttf',
    }.entries) {
      await (FontLoader(
        entry.key,
      )..addFont(rootBundle.load('assets/fonts/${entry.value}'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('Render all 13 reference screens', (tester) async {
    tester.view.physicalSize = const Size(412, 917);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final boundary = GlobalKey();
    Future<void> resize(double height) async {
      tester.view.physicalSize = Size(412, height);
      await tester.binding.setSurfaceSize(Size(412, height));
      await tester.pumpAndSettle();
    }

    Future<void> capture(String name, {bool full = false}) async {
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(tester.element(find.byType(Scaffold).first))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(MaterialApp).first);
      await tester.runAsync(() async {
        for (final name in [
          'franco',
          'school-logo',
          'google',
          'frame-553',
          'frame-538',
        ]) {
          await precacheImage(AssetImage('assets/ui/$name.png'), context);
        }
      });
      await tester.pumpAndSettle();
      if (full) {
        final scroll = tester
            .state<ScrollableState>(find.byType(Scrollable).first)
            .position;
        scroll.jumpTo(0);
        for (var i = 0; i < 3; i++) {
          if (scroll.maxScrollExtent < 1) break;
          await resize(
            tester.view.physicalSize.height + scroll.maxScrollExtent,
          );
        }
      }
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final picture = await render.toImage();
        final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
        final file = File('build/previews/$name.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        picture.dispose();
      });
      expect(tester.takeException(), isNull, reason: name);
    }

    Future<void> tap(String label) async {
      final target = find.text(label).first;
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tester.pumpWidget(
      RepaintBoundary(key: boundary, child: const CvuApp()),
    );
    await capture('login');
    await tap('Sign up');
    await capture('signup');
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'student');
    await tester.enterText(find.byType(TextFormField).at(2), 'sample123');
    await tester.enterText(find.byType(TextFormField).at(3), 'sample123');
    await tap('Create Account');
    await tester.enterText(find.byType(TextFormField).at(0), '2023-0000');
    await tap('Send Verification Code');
    await tester.enterText(find.byType(TextFormField).at(1), '8888');
    await capture('verify');
    await tap('Verify');
    await capture('linked');
    await tap('Next');
    await capture('no-record');
    await tap('Back to Homepage');
    await tap('Create Account');
    await tester.enterText(find.byType(TextFormField).at(0), '2023-2636');
    await tap('Send Verification Code');
    await tester.enterText(find.byType(TextFormField).at(1), '8888');
    await tap('Verify');
    await tap('Next');
    await capture('active-record');
    await tap('Go to Dashboard');
    const heights = [905.0, 703.0, 703.0, 1119.0, 1364.0, 842.0];
    for (var i = 0; i < pages.length; i++) {
      await resize(917);
      if (i > 0) {
        await tester.tap(find.byTooltip('Open navigation'));
        await tester.pumpAndSettle();
        await tap(pages[i].toUpperCase());
      }
      await resize(heights[i]);
      await capture(pages[i].toLowerCase().replaceAll(' ', '-'), full: true);
    }
    await resize(917);
    await tester.tap(find.byTooltip('Open navigation'));
    await tester.pumpAndSettle();
    await capture('navigation');
  });
}
