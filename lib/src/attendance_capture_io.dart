import 'dart:io';

import 'package:flutter/services.dart';

import 'attendance_photo.dart';

Future<AttendancePhoto?> captureAttendancePhoto({
  required String label,
  double? latitude,
  double? longitude,
  double? accuracy,
}) async {
  final result = await const MethodChannel('cvu/device')
      .invokeMapMethod<String, dynamic>('capturePhoto', {
        'label': label,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
        if (accuracy != null) 'accuracy': accuracy,
      });
  final path = result?['path'];
  if (path is! String || path.isEmpty) return null;
  final file = File(path);
  if (!await file.exists()) return null;
  return AttendancePhoto(
    bytes: await file.readAsBytes(),
    name: path.split(Platform.pathSeparator).last,
  );
}
