import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'attendance_photo.dart';
import 'attendance_capture_io.dart'
    if (dart.library.html) 'attendance_capture_web.dart'
    as platform;

export 'attendance_photo.dart';

Future<AttendancePhoto?> captureAttendancePhoto({
  required String label,
  double? latitude,
  double? longitude,
  double? accuracy,
}) => platform.captureAttendancePhoto(
  label: label,
  latitude: latitude,
  longitude: longitude,
  accuracy: accuracy,
);

Future<AttendancePhoto> watermarkAttendancePhoto({
  required AttendancePhoto photo,
  required String label,
  required String userName,
  required String studentId,
  required double latitude,
  required double longitude,
  required double accuracy,
}) async {
  if (!kIsWeb) return photo;

  final codec = await ui.instantiateImageCodec(
    photo.bytes,
    targetWidth: 900,
    allowUpscaling: false,
  );
  try {
    final frame = await codec.getNextFrame();
    final source = frame.image;
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    final imageRect = ui.Rect.fromLTWH(
      0,
      0,
      source.width.toDouble(),
      source.height.toDouble(),
    );
    canvas.drawImage(source, ui.Offset.zero, ui.Paint());

    final fontSize = math.max(14.0, source.width * 0.016).toDouble();
    final horizontalPadding = fontSize * 0.8;
    final verticalPadding = fontSize * 0.6;
    final lineHeight = fontSize * 1.35;
    final lines = [
      '$label · ${DateTime.now().toLocal().toIso8601String().replaceFirst('T', ' ').split('.').first}',
      '$userName · ${studentId.isEmpty ? 'Student ID unavailable' : studentId}',
      'GPS ${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)} ±${accuracy.toStringAsFixed(1)}m',
    ];
    final boxHeight = verticalPadding * 2 + lineHeight * lines.length;
    canvas.drawRect(
      ui.Rect.fromLTWH(
        0,
        source.height - boxHeight,
        source.width.toDouble(),
        boxHeight,
      ),
      ui.Paint()..color = const ui.Color(0xB3051226),
    );
    for (var index = 0; index < lines.length; index++) {
      final painter = TextPainter(
        text: TextSpan(
          text: lines[index],
          style: TextStyle(
            color: index == 0 ? const Color(0xFFFFCD53) : Colors.white,
            fontSize: fontSize,
            fontWeight: index == 0 ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: source.width - horizontalPadding * 2);
      painter.paint(
        canvas,
        ui.Offset(
          horizontalPadding,
          source.height - boxHeight + verticalPadding + lineHeight * index,
        ),
      );
      painter.dispose();
    }

    final output = await recorder.endRecording().toImage(
      imageRect.width.toInt(),
      imageRect.height.toInt(),
    );
    source.dispose();
    try {
      final encoded = await output.toByteData(format: ui.ImageByteFormat.png);
      if (encoded == null) {
        throw StateError('Unable to encode watermarked attendance photo.');
      }
      return AttendancePhoto(
        bytes: encoded.buffer.asUint8List(
          encoded.offsetInBytes,
          encoded.lengthInBytes,
        ),
        name:
            'attendance-watermarked-${DateTime.now().millisecondsSinceEpoch}.png',
      );
    } finally {
      output.dispose();
    }
  } finally {
    codec.dispose();
  }
}
