// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;
import 'dart:typed_data';

import 'attendance_photo.dart';

Future<AttendancePhoto?> captureAttendancePhoto({
  required String label,
  double? latitude,
  double? longitude,
  double? accuracy,
}) async {
  final input = html.FileUploadInputElement()
    ..accept = 'image/jpeg,image/png,image/webp'
    ..multiple = false
    ..setAttribute('capture', 'environment');
  input.style
    ..position = 'fixed'
    ..left = '-10000px';
  html.document.body?.append(input);

  final selection = Completer<html.File?>();
  final changeSubscription = input.onChange.listen((_) {
    if (!selection.isCompleted) {
      selection.complete(
        input.files?.isNotEmpty == true ? input.files!.first : null,
      );
    }
  });
  void onCancel(html.Event _) {
    if (!selection.isCompleted) selection.complete(null);
  }

  input.addEventListener('cancel', onCancel);
  final focusSubscription = html.window.onFocus.listen((_) {
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!selection.isCompleted) {
        selection.complete(
          input.files?.isNotEmpty == true ? input.files!.first : null,
        );
      }
    });
  });

  try {
    // Called directly from the attendance button so browsers allow the picker.
    input.click();
    final file = await selection.future;
    if (file == null) return null;

    final reader = html.FileReader()..readAsArrayBuffer(file);
    await reader.onLoadEnd.first;
    final result = reader.result;
    if (reader.error != null || result is! ByteBuffer) return null;

    return AttendancePhoto(
      bytes: Uint8List.view(result),
      name: file.name.isEmpty ? 'attendance.jpg' : file.name,
    );
  } finally {
    await changeSubscription.cancel();
    input.removeEventListener('cancel', onCancel);
    await focusSubscription.cancel();
    input.remove();
  }
}
