import 'dart:typed_data';

class AttendancePhoto {
  const AttendancePhoto({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;
}
