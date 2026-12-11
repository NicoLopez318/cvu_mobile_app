import 'dart:io';

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'avatar_url.dart';
import 'attendance_capture.dart';
import 'auth.dart';
import 'model.dart';
import 'style.dart';
import 'student_manual.dart';

const pages = [
  'Dashboard',
  'Violations',
  'Community Service',
  'Duty Journal',
  'Profile',
  'Settings',
];
const pageIcons = [
  Icons.dashboard,
  Icons.warning_rounded,
  Icons.campaign,
  Icons.assignment_ind_outlined,
  Icons.contact_page,
  Icons.settings,
];

class Portal extends StatefulWidget {
  const Portal({super.key, required this.studentId, required this.state});
  final String studentId;
  final AppState state;
  @override
  State<Portal> createState() => _PortalState();
}

class _PortalState extends State<Portal> with WidgetsBindingObserver {
  int page = 0;
  bool overall = false, cameraBusy = false;
  bool locationBusy = false;
  bool updatingPreferences = false;
  bool profilePhotoBusy = false;
  String? uploadedAvatar;
  String? inPhoto, outPhoto;
  bool journalSubmitted = false;
  String taskDraft = '', hoursDraft = '', reflectionDraft = '';
  int get approved => completedHours ~/ 60;
  int get assigned => assignedHours > 0 ? (assignedHours / 60).ceil() : 0;
  int get daily {
    final now = DateTime.now();
    return (serviceRecord?.attendance
                .where((entry) {
                  final timeIn = entry.timeIn;
                  return entry.status == 'approved' &&
                      timeIn != null &&
                      DateUtils.isSameDay(timeIn.toLocal(), now);
                })
                .fold(0, (total, entry) => total + entry.minutes) ??
            0) ~/
        60;
  }

  int get dailyTarget => 8;

  String get profileName => widget.state.profile?.name ?? 'Student';
  String get profileEmail => widget.state.profile?.email ?? '';
  String get profilePhone => widget.state.profile?.phone ?? '';
  String get profileStudentId =>
      widget.state.profile?.studentId ?? widget.studentId;
  String get profileCourse => widget.state.profile?.course ?? '';
  String get profileYearLevel => widget.state.profile?.yearLevel ?? '';
  String? get profileAvatar => uploadedAvatar ?? widget.state.profile?.avatar;
  bool? get profileTwoFactor => widget.state.profile?.twoFactor;

  List<MobileRecord> get violationRecords =>
      List<MobileRecord>.of(widget.state.records?.records ?? const [])
        ..sort((a, b) => a.id.compareTo(b.id));
  List<MobileRecord> get activeViolations => violationRecords
      .where((record) => record.status.toLowerCase() == 'active')
      .toList();
  MobileRecord? get serviceRecord => activeViolations.firstOrNull;
  MobileRecord? get currentRecord =>
      serviceRecord ?? violationRecords.lastOrNull;
  MobileAttendance? get openAttendance => serviceRecord?.attendance
      .where((entry) => entry.status == 'in_progress' && entry.timeOut == null)
      .firstOrNull;
  MobileAttendance? get currentAttendance {
    final attendance = openAttendance;
    if (attendance != null) return attendance;
    final record = serviceRecord;
    if (record == null) return null;
    final now = DateTime.now();
    return record.attendance.where((entry) {
      final timeIn = entry.timeIn;
      return timeIn != null && DateUtils.isSameDay(timeIn.toLocal(), now);
    }).firstOrNull;
  }

  DateTime? get timeIn => currentAttendance?.timeIn?.toLocal();
  DateTime? get timeOut => currentAttendance?.timeOut?.toLocal();
  int get assignedHours =>
      violationRecords.fold(0, (s, r) => s + r.requiredMinutes);
  int get completedHours =>
      violationRecords.fold(0, (s, r) => s + r.approvedMinutes);
  int get remainingHours =>
      ((assignedHours - completedHours).clamp(0, assignedHours) / 60).ceil();
  int get completionPercent =>
      assignedHours > 0 ? (completedHours / assignedHours * 100).round() : 0;
  int get activeViolationCount => activeViolations.length;
  String get currentViolationNumber => currentRecord?.number ?? 'None';
  bool get studentIdConfirmed =>
      widget.state.records?.studentIdConfirmed ?? false;

  List<MobileEvent> get eventList => widget.state.events?.events ?? const [];
  String get academicYear => widget.state.tuition?.academicYear ?? '';
  String get semester => widget.state.tuition?.semester ?? '';
  int get completeDays => violationRecords
      .expand((record) => record.attendance)
      .where((entry) => entry.status == 'approved')
      .map((entry) => entry.timeIn?.toLocal())
      .whereType<DateTime>()
      .map(DateUtils.dateOnly)
      .toSet()
      .length;
  MobileEvent? get nextEvent => eventList.isNotEmpty ? eventList.first : null;
  String get nextEventLabel {
    final e = nextEvent;
    if (e == null) return 'No upcoming events';
    final d = e.startsAt;
    if (d == null) return e.title;
    return '${e.title} · ${d.month}/${d.day}/${d.year}';
  }

  /// Sequential violation processing: a later violation cannot be worked on while
  /// an earlier one is still active/incomplete.
  String? get blockedByPriorViolation => null;

  bool _isLocked(MobileRecord record) =>
      record.status.toLowerCase() == 'active' && serviceRecord?.id != record.id;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.addListener(_onAppStateChanged);
    if (api.hasSession) widget.state.load();
  }

  @override
  void didUpdateWidget(covariant Portal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state != widget.state) {
      oldWidget.state.removeListener(_onAppStateChanged);
      widget.state.addListener(_onAppStateChanged);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && api.hasSession) {
      widget.state.reload();
    }
  }

  void _onAppStateChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.state.removeListener(_onAppStateChanged);
    super.dispose();
  }

  void go(int index) => setState(() => page = index);

  void _openStudentManual() => Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => const StudentManualPage()));

  void details(String title, Widget content) => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(child: content),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Close'),
        ),
      ],
    ),
  );

  Future<void> capture(bool entering) async {
    final record = serviceRecord;
    if (cameraBusy ||
        locationBusy ||
        record == null ||
        widget.state.recordsError != null)
      return;
    if (!kIsWeb && !Platform.isAndroid) {
      notice(context, 'Live attendance capture is available on Android.');
      return;
    }
    if (!studentIdConfirmed) {
      await _confirmStudentIdDialog();
      return;
    }
    setState(() => cameraBusy = true);
    try {
      AttendancePhoto? photo;
      // Open the browser picker directly from the button tap so browsers allow
      // access to the camera or selected photo.
      if (kIsWeb) {
        photo = await captureAttendancePhoto(
          label: 'iServe CVU · ${entering ? 'Time-in' : 'Time-out'}',
        );
        if (!mounted || photo == null) return;
      }

      // Capture GPS location (required by backend for attendance validation).
      locationBusy = true;
      late final Position location;
      try {
        final serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          if (!mounted) return;
          notice(
            context,
            'Location services are disabled. Enable location in device settings and try again.',
          );
          return;
        }
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
          if (permission == LocationPermission.denied) {
            if (!mounted) return;
            notice(
              context,
              'Location permission is required for attendance. Grant it in device settings and try again.',
            );
            return;
          }
        }
        if (permission == LocationPermission.deniedForever) {
          if (!mounted) return;
          notice(
            context,
            'Location permission is permanently denied. Enable it in app settings to record attendance.',
          );
          return;
        }
        if (permission != LocationPermission.whileInUse &&
            permission != LocationPermission.always) {
          if (!mounted) return;
          notice(context, 'Location permission is required for attendance.');
          return;
        }
        location = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high,
          timeLimit: const Duration(seconds: 15),
        );
      } catch (_) {
        if (!mounted) return;
        notice(
          context,
          'Unable to get location. Enable location and try again.',
        );
        return;
      } finally {
        locationBusy = false;
      }
      if (!mounted) return;
      photo ??= await captureAttendancePhoto(
        label: 'iServe CVU · ${entering ? 'Time-in' : 'Time-out'}',
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: location.accuracy,
      );
      if (!mounted) return;
      if (photo == null) {
        notice(context, 'Unable to read the captured attendance photo.');
        return;
      }
      photo = await watermarkAttendancePhoto(
        photo: photo,
        label: 'iServe CVU · ${entering ? 'TIME IN' : 'TIME OUT'}',
        userName: widget.state.profile?.name ?? 'Student',
        studentId: widget.state.profile?.studentId ?? '',
        latitude: location.latitude,
        longitude: location.longitude,
        accuracy: location.accuracy,
      );
      // Submit attendance evidence to backend.
      final clockResult = await api.clock(
        action: entering ? 'in' : 'out',
        assignmentId: record.id,
        photoBytes: photo.bytes,
        photoName: photo.name,
        lat: location.latitude,
        lng: location.longitude,
        accuracy: location.accuracy,
      );
      if (!mounted) return;
      await widget.state.refreshRecords();
      if (!mounted) return;
      if (clockResult.ok) {
        notice(
          context,
          entering
              ? 'Time-in submitted to CVU.'
              : 'Time-out submitted to CVU. Approved hours remain unchanged.',
        );
      } else if (clockResult.message?.contains('Confirm your Student ID') ==
          true) {
        notice(
          context,
          clockResult.message ?? 'Confirm your Student ID and try again.',
        );
      } else {
        notice(
          context,
          entering
              ? 'Time-in failed: ${clockResult.message}'
              : 'Time-out failed: ${clockResult.message}',
        );
      }
    } on PlatformException catch (e) {
      if (mounted) notice(context, e.message ?? 'Unable to open the camera.');
    } on MissingPluginException {
      if (mounted) {
        notice(
          context,
          'Restart the Android app to load the camera integration.',
        );
      }
    } catch (e) {
      if (mounted) notice(context, 'Unable to capture attendance evidence.');
    } finally {
      if (mounted) setState(() => cameraBusy = false);
    }
  }

  Future<void> changePhoto() async {
    if (profilePhotoBusy) return;
    setState(() => profilePhotoBusy = true);
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (!mounted || file == null) return;
      const maxPhotoBytes = 2 * 1024 * 1024;

      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty || bytes.length > maxPhotoBytes) {
        notice(context, 'Select a valid image no larger than 2 MB.');
        return;
      }

      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Change profile photo?'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Use this photo for your profile?'),
              const SizedBox(height: 16),
              ClipOval(
                child: Image.memory(
                  bytes,
                  width: 144,
                  height: 144,
                  fit: BoxFit.cover,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Change photo'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
      final result = await api.updateAvatar(name: file.name, bytes: bytes);
      if (!mounted) return;
      if (result.error != null || result.avatar == null) {
        notice(context, result.error ?? 'Unable to upload photo.');
        return;
      }

      setState(() => uploadedAvatar = result.avatar);
      final refreshed = await api.profile();
      if (!mounted) return;
      if (refreshed.ok) {
        widget.state.profile = refreshed;
        setState(() => uploadedAvatar = null);
        widget.state.update();
      }
      notice(context, 'Profile photo updated.');
    } catch (_) {
      if (mounted) notice(context, 'Unable to select or upload the photo.');
    } finally {
      if (mounted) setState(() => profilePhotoBusy = false);
    }
  }

  /// Shows a dialog asking the user to confirm their Student ID before
  /// attendance can be recorded.
  Future<void> _confirmStudentIdDialog() async {
    final controller = TextEditingController();
    var confirming = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, refreshDialog) => AlertDialog(
          title: const Text('Confirm Student ID'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Your Student ID must be confirmed before recording attendance.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                key: const ValueKey('student-id-field'),
                onChanged: (_) => refreshDialog(() {}),
                decoration: const InputDecoration(
                  labelText: 'Student ID *',
                  border: OutlineInputBorder(),
                ),
                maxLength: 40,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: confirming ? null : () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: confirming || controller.text.trim().isEmpty
                  ? null
                  : () async {
                      final id = controller.text.trim();
                      refreshDialog(() => confirming = true);
                      final result = await api.confirmStudent(studentId: id);
                      if (!mounted || !dialog.mounted) return;
                      if (result.ok) {
                        Navigator.pop(dialog);
                        await widget.state.reload();
                        if (!mounted) return;
                        setState(() {});
                        notice(context, 'Student ID confirmed.');
                      } else {
                        refreshDialog(() => confirming = false);
                        notice(context, 'Confirm failed: ${result.message}');
                      }
                    },
              child: Text(confirming ? 'Confirming...' : 'Confirm'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: page == 4 || page == 5 ? profileBackground : background,
    appBar: AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 60,
      titleSpacing: 12,
      title: Row(
        children: [
          Image.asset('assets/ui/school-logo.png', width: 36, height: 52),
          const SizedBox(width: 16),
          const Expanded(
            child: Text(
              'Character & Values Portal',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
      actions: [
        Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.only(right: 14),
            child: IconButton(
              tooltip: 'Open navigation',
              onPressed: () => Scaffold.of(context).openEndDrawer(),
              icon: const Icon(Icons.menu, size: 25, weight: 200),
            ),
          ),
        ),
      ],
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Color(0xFF66676A), thickness: .7),
      ),
    ),
    endDrawer: Drawer(
      width: 271,
      backgroundColor: background,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 12, 12, 22),
          children: [
            for (var i = 0; i < pages.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  minLeadingWidth: 30,
                  horizontalTitleGap: 24,
                  leading: Icon(pageIcons[i], color: Colors.white, size: 31),
                  title: Text(
                    pages[i].toUpperCase(),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w300,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    go(i);
                  },
                ),
              ),
            const SizedBox(height: 20),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.book, color: Colors.white, size: 31),
              title: const Text(
                'STUDENT MANUAL',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w300),
              ),
              onTap: () {
                Navigator.pop(context);
                _openStudentManual();
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.logout, color: Colors.red, size: 34),
              title: const Text('Log out', style: TextStyle(color: Colors.red)),
              onTap: () async {
                final confirmed = await showDialog<bool>(
                  context: context,
                  builder: (dialog) => AlertDialog(
                    title: const Text('Log out?'),
                    content: const Text('Are you sure you want to log out?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialog, false),
                        child: const Text('Cancel'),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.pop(dialog, true),
                        child: const Text('Log out'),
                      ),
                    ],
                  ),
                );
                if (!mounted || confirmed != true) return;
                final navigator = Navigator.of(context);
                await api.logout();
                if (!mounted) return;
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute<void>(builder: (_) => const AuthPage()),
                  (_) => false,
                );
              },
            ),
          ],
        ),
      ),
    ),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: ListView(
          key: ValueKey(page),
          padding: const EdgeInsets.fromLTRB(14, 15, 14, 22),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pages[page],
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Caption(
                    [
                      'Your conduct values, and assigned responsibilities at a glance',
                      'Review the official record, assigned requirements, and completion status',
                      'Track assigned hours, verified attendance, schedules, and completion status',
                      'A Duty Journal is a record of the student’s completed community service tasks, hours, and supervisor verification.',
                      'View your student information and conduct record',
                      'Manage your notifications, account security, and preferences',
                    ][page],
                    size: 12,
                  ),
                ],
              ),
            ),
            SizedBox(height: page == 5 ? 33 : 16),
            ...switch (page) {
              0 => dashboard(),
              1 => violations(),
              2 => service(),
              3 => journal(),
              4 => profile(),
              _ => settings(),
            },
          ],
        ),
      ),
    ),
  );

  bool get expandedText => MediaQuery.textScalerOf(context).scale(12) > 14;
  Widget gap([double height = 8]) => SizedBox(height: height);
  Widget heading(String text) => Text(
    text,
    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
  );
  Widget row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 46, child: Caption(label, size: 11)),
        const SizedBox(width: 8),
        Expanded(
          flex: 54,
          child: Text(value, style: const TextStyle(fontSize: 10.5)),
        ),
      ],
    ),
  );
  Widget avatar(double size) {
    final remotePhoto = resolveAvatarUrl(profileAvatar, apiBaseUrl);
    final fallback = Container(
      color: const Color(0xFF1D1236),
      alignment: Alignment.center,
      child: Text(
        initialsForName(profileName),
        style: TextStyle(
          color: Colors.white,
          fontSize: size * .34,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final Widget photo;
    if (remotePhoto != null && remotePhoto.isNotEmpty) {
      photo = Image.network(
        remotePhoto,
        fit: BoxFit.cover,
        frameBuilder: (context, child, frame, wasSynchronouslyLoaded) =>
            wasSynchronouslyLoaded || frame != null ? child : fallback,
        errorBuilder: (_, _, _) => fallback,
      );
    } else {
      photo = fallback;
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: electric),
        boxShadow: [
          BoxShadow(color: electric.withValues(alpha: .4), blurRadius: 20),
        ],
      ),
      child: ClipOval(child: photo),
    );
  }

  Widget circleProgress([double size = 62]) => SizedBox(
    width: size,
    height: size,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF1D1236),
          ),
        ),
        SizedBox.expand(
          child: CircularProgressIndicator(
            value: .7,
            strokeWidth: size / 10,
            color: blue,
            backgroundColor: const Color(0xFF092F78),
            strokeAlign: -1,
          ),
        ),
        Text(
          '$completionPercent%',
          style: TextStyle(fontSize: size * .23, fontWeight: FontWeight.w600),
        ),
      ],
    ),
  );
  Widget pair(Widget a, Widget b, {double spacing = 15}) => LayoutBuilder(
    builder: (_, constraints) => constraints.maxWidth < 330 || expandedText
        ? Column(children: [a, gap(), b])
        : IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: a),
                SizedBox(width: spacing),
                Expanded(child: b),
              ],
            ),
          ),
  );
  Widget labelIcon(
    IconData icon,
    String text, {
    double size = 10,
    Color color = muted,
  }) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 19, color: color),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          text,
          style: TextStyle(
            fontSize: size < 11 ? 11 : size,
            color: color,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    ],
  );
  Widget statCard(Widget content) => PortalCard(
    padding: 16,
    radius: 17,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 64),
      child: Center(child: content),
    ),
  );

  List<Widget> dashboard() => [
    if (widget.state.loadError != null)
      PortalCard(
        padding: 12,
        child: Text(
          'Error: ${widget.state.loadError}',
          style: const TextStyle(color: Colors.red, fontSize: 12),
        ),
      ),
    PortalCard(
      padding: 21,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profileName,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    gap(12),
                    Caption(
                      profileCourse.isNotEmpty && profileYearLevel.isNotEmpty
                          ? '$profileCourse · $profileYearLevel'
                          : profileCourse.isNotEmpty
                          ? profileCourse
                          : profileYearLevel.isNotEmpty
                          ? profileYearLevel
                          : '',
                      size: 10.5,
                    ),
                    gap(5),
                    Caption('Student ID: ${profileStudentId}', size: 10.5),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              avatar(76),
            ],
          ),
          gap(21),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                height: 25,
                child: FilledButton(
                  onPressed: () => go(4),
                  style: FilledButton.styleFrom(
                    backgroundColor: electric,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    side: const BorderSide(color: blue),
                    textStyle: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontSize: 9,
                    ),
                  ),
                  child: const Text('VIEW PROFILE'),
                ),
              ),
              labelIcon(
                Icons.calendar_month,
                academicYear.isNotEmpty ? academicYear : '',
                size: 9,
              ),
              labelIcon(
                Icons.menu_book,
                semester.isNotEmpty ? semester : '',
                size: 9,
              ),
            ],
          ),
          gap(4),
        ],
      ),
    ),
    pair(
      statCard(
        Row(
          children: [
            const WarningMark(size: 49, shield: true),
            const SizedBox(width: 8),
            const Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Action\nRequired',
                    style: TextStyle(
                      color: amber,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
                    ),
                  ),
                  SizedBox(height: 7),
                  Caption('Current standing', size: 9),
                ],
              ),
            ),
          ],
        ),
      ),
      statCard(
        InkWell(
          onTap: () => go(1),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: amber),
                ),
                child: const Icon(
                  Icons.summarize_outlined,
                  color: amber,
                  size: 24,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeViolationCount > 0
                          ? '$activeViolationCount ACTIVE'
                          : 'NO ACTIVE',
                      style: TextStyle(
                        color: amber,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 5),
                    Caption('Violation $currentViolationNumber', size: 9),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    gap(),
    if (violationRecords.isNotEmpty) ...[
      pair(
        statCard(
          Row(
            children: [
              circleProgress(),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$completionPercent%',
                      style: TextStyle(
                        color: blue,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 5),
                    Caption('Community\nService', size: 10),
                    SizedBox(height: 4),
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: '$completedHours',
                            style: TextStyle(
                              color: blue,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          TextSpan(text: ' of $assignedHours hours'),
                        ],
                      ),
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        statCard(
          Row(
            children: [
              Icon(Icons.check_circle_outline, color: green, size: 54),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$completeDays OF ${violationRecords.length}',
                      style: TextStyle(
                        color: green,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 8),
                    Caption('Complete Days', size: 10),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      gap(12),
      ProgressCard(
        title: overall ? 'Overall' : 'Daily',
        hours: overall ? approved : daily,
        total: overall ? assigned : dailyTarget,
        controls: Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 3),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              progressToggle(false),
              const SizedBox(width: 35),
              progressToggle(true),
            ],
          ),
        ),
        footer: overall
            ? '$remainingHours hours remaining'
            : '$remainingHours hours remaining                 Next: $nextEventLabel',
      ),
      gap(),
    ] else ...[
      const Center(child: Caption('No community service assigned.', size: 11)),
    ],
    gap(),
    PortalCard(
      padding: 0,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(21, 15, 18, 4),
            child: heading('RECORD & NEXT STEP'),
          ),
          if (violationRecords.isNotEmpty) ...[
            recordStep(
              Icons.speaker_notes_outlined,
              'Recorded Offense',
              currentViolationNumber == 'None' ? '' : currentViolationNumber,
              () => go(1),
            ),
            recordStep(
              Icons.calendar_month_outlined,
              'Community Service',
              '$remainingHours hours left · Next: $nextEventLabel',
              () => go(2),
            ),
          ] else ...[
            const Caption('No violation records on file.', size: 10),
          ],
          const Divider(height: 1, color: Color(0xFF4F5260), thickness: .5),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            child: Center(
              child: Caption(
                'Resolution requires authorized verification.',
                size: 9,
              ),
            ),
          ),
        ],
      ),
    ),
    gap(),
    // iServe APK advertisement banner — inactive until an authorized download link is provided.
    PortalCard(
      padding: 20,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.download, color: electric, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'iServe Mobile App Update',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'A new version of the iServe mobile app is not yet available.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: null,
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Color(0xFF130A69)),
              minimumSize: const Size(0, 40),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(9),
              ),
            ),
            child: const Text(
              'Download APK',
              style: TextStyle(fontSize: 12, color: Color(0xFF6C757D)),
            ),
          ),
        ],
      ),
    ),
  ];
  Widget progressToggle(bool value) => InkWell(
    onTap: () => setState(() => overall = value),
    borderRadius: BorderRadius.circular(20),
    child: Column(
      children: [
        Container(
          width: 40,
          height: 22,
          decoration: BoxDecoration(
            color: const Color(0xFF040D20),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: overall == value ? blue : const Color(0xFF130A69),
            ),
            boxShadow: overall == value
                ? [BoxShadow(color: blue.withValues(alpha: .7), blurRadius: 10)]
                : [],
          ),
          child: Icon(Icons.schedule, size: 13, color: value ? green : blue),
        ),
        const SizedBox(height: 2),
        Text(
          value ? 'Overall' : 'Daily',
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w500),
        ),
      ],
    ),
  );
  Widget recordStep(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback? action,
  ) => InkWell(
    onTap: action,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 23, color: blue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 10.5)),
                Caption(subtitle, size: 10),
              ],
            ),
          ),
        ],
      ),
    ),
  );

  List<Widget> violations() {
    final records = violationRecords;
    final current = currentRecord;
    final recordsError = widget.state.recordsError ?? widget.state.loadError;

    return [
      PortalCard(
        padding: 5,
        radius: 9,
        glow: true,
        child: Wrap(
          spacing: 10,
          runSpacing: 4,
          children: [
            labelIcon(
              Icons.school_outlined,
              profileName,
              size: 9,
              color: Colors.white,
            ),
            labelIcon(
              Icons.school_outlined,
              profileCourse.isNotEmpty && profileYearLevel.isNotEmpty
                  ? '$profileCourse · $profileYearLevel'
                  : profileCourse.isNotEmpty
                  ? profileCourse
                  : profileYearLevel.isNotEmpty
                  ? profileYearLevel
                  : '',
              size: 9,
              color: Colors.white,
            ),
            labelIcon(
              Icons.badge_outlined,
              'Student ID: ${profileStudentId}',
              size: 9,
              color: Colors.white,
            ),
          ],
        ),
      ),
      gap(),
      if (current != null) ...[
        PortalCard(
          padding: 22,
          bottomPadding: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                serviceRecord == null
                    ? 'LATEST RECORD STATUS'
                    : 'CURRENT RECORD STATUS',
              ),
              gap(13),
              Row(
                children: [
                  const WarningMark(size: 70),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Violation Record',
                          style: TextStyle(
                            color: amber,
                            fontSize: 23,
                            fontWeight: FontWeight.w600,
                            letterSpacing: .3,
                          ),
                        ),
                        gap(7),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            badge(
                              '${current.severity.isEmpty ? 'UNSPECIFIED' : current.severity.toUpperCase()} OFFENSE',
                              amber,
                            ),
                            badge(
                              current.status.replaceAll('_', ' ').toUpperCase(),
                              blue,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              gap(24),
              if (blockedByPriorViolation != null)
                PortalCard(
                  padding: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.warning_amber_rounded,
                            color: amber,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Violation ${blockedByPriorViolation} must be completed before the next violation can be processed.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: amber,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Caption(
                        'Sequential processing is enforced: resolve the earlier violation first.',
                        size: 10,
                      ),
                    ],
                  ),
                ),
              if (blockedByPriorViolation == null)
                const Divider(color: Color(0xFF4D4E59), thickness: .7),
              gap(2),
              LayoutBuilder(
                builder: (_, c) => c.maxWidth < 320 || expandedText
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          recordMeta(
                            Icons.speaker_notes_outlined,
                            'Record Number',
                            current.number,
                          ),
                          gap(),
                          recordMeta(
                            Icons.calendar_month,
                            'Date Recorded',
                            _dateLabel(current.createdAt),
                          ),
                          gap(),
                          recordMeta(
                            Icons.schedule,
                            'Last Updated',
                            _dateLabel(current.updatedAt),
                          ),
                        ],
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: recordMeta(
                              Icons.speaker_notes_outlined,
                              'Record Number',
                              current.number,
                            ),
                          ),
                          Expanded(
                            child: recordMeta(
                              Icons.calendar_month,
                              'Date Recorded',
                              _dateLabel(current.createdAt),
                            ),
                          ),
                          Expanded(
                            child: recordMeta(
                              Icons.schedule,
                              'Last Updated',
                              _dateLabel(current.updatedAt),
                            ),
                          ),
                        ],
                      ),
              ),
              gap(12),
              Center(
                child: SizedBox(
                  width: 177,
                  child: FilledButton(
                    onPressed: fullRecord,
                    child: const Text('View Full Record'),
                  ),
                ),
              ),
            ],
          ),
        ),
        gap(),
        PortalCard(
          padding: 22,
          bottomPadding: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('REQUIREMENT PROGRESS'),
              gap(32),
              LayoutBuilder(
                builder: (_, c) {
                  final info = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading('Community Service'),
                      gap(19),
                      Wrap(
                        spacing: 17,
                        runSpacing: 8,
                        children: [
                          requirement(
                            'Assigned',
                            '$assignedHours Hours',
                            Colors.white,
                          ),
                          requirement(
                            'Completed',
                            '$completedHours Hours',
                            green,
                          ),
                          requirement(
                            'Remaining',
                            '$remainingHours Hours',
                            amber,
                          ),
                        ],
                      ),
                      gap(17),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Caption(
                          'Next Schedule\n$nextEventLabel',
                          size: 10,
                        ),
                      ),
                    ],
                  );
                  return c.maxWidth < 300 || expandedText
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [circleProgress(100), gap(18), info],
                        )
                      : Row(
                          children: [
                            circleProgress(100),
                            const SizedBox(width: 14),
                            Expanded(child: info),
                          ],
                        );
                },
              ),
              gap(18),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var i = 0; i < 5; i++)
                    Expanded(
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 2,
                                  color: i == 0
                                      ? Colors.transparent
                                      : Colors.grey,
                                ),
                              ),
                              Icon(
                                i == 4 ? Icons.lock : Icons.check_circle,
                                size: 13,
                                color: i == 4 ? Colors.grey : green,
                              ),
                              Expanded(
                                child: Container(
                                  height: 2,
                                  color: i == 4
                                      ? Colors.transparent
                                      : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                          gap(6),
                          Text(
                            [
                              'Recorded offense',
                              'Deliberation',
                              'Decision',
                              'Community Service',
                              'Verification',
                            ][i],
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 10,
                              color: muted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              gap(14),
              Center(
                child: SizedBox(
                  width: 177,
                  child: FilledButton(
                    onPressed: () => go(2),
                    child: const Text('View Service Details'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      if (recordsError != null)
        PortalCard(
          padding: 16,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  recordsError,
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
              TextButton(
                onPressed: () async {
                  if (widget.state.loadError != null) {
                    await widget.state.reload();
                  } else {
                    await widget.state.refreshRecords();
                  }
                  if (mounted) setState(() {});
                },
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      if (records.isNotEmpty && !studentIdConfirmed)
        const PortalCard(
          padding: 14,
          child: Text(
            'Your records are visible. Confirm your Student ID before recording community service attendance.',
            style: TextStyle(color: amber, fontSize: 12),
          ),
        ),
      if (!widget.state.recordsLoaded && recordsError == null)
        const PortalCard(
          padding: 18,
          child: Center(child: CircularProgressIndicator()),
        ),
      if (widget.state.recordsLoaded && recordsError == null && records.isEmpty)
        const PortalCard(
          padding: 22,
          glow: true,
          child: Center(
            child: Caption(
              'No violation records are assigned to this account.',
              size: 12,
            ),
          ),
        ),
      if (records.isNotEmpty) ...[
        PortalCard(
          padding: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('ALL VIOLATION RECORDS'),
              gap(12),
              for (var index = 0; index < records.length; index++) ...[
                _violationRecordCard(records[index]),
                if (index < records.length - 1) gap(10),
              ],
            ],
          ),
        ),
      ],
    ];
  }

  Widget _violationRecordCard(MobileRecord record) {
    final locked = _isLocked(record);
    final status = locked
        ? 'LOCKED'
        : record.status.trim().isEmpty
        ? 'STATUS UNAVAILABLE'
        : record.status.replaceAll('_', ' ').toUpperCase();
    final statusColor = locked
        ? amber
        : switch (record.status.toLowerCase()) {
            'completed' => green,
            'active' => amber,
            _ => blue,
          };
    final progress = record.requiredMinutes > 0
        ? (record.approvedMinutes / record.requiredMinutes)
              .clamp(0.0, 1.0)
              .toDouble()
        : null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF171A24),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF3C4050)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  record.number.trim().isEmpty
                      ? 'Violation record'
                      : record.number,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              badge(status, statusColor),
            ],
          ),
          gap(6),
          Text(
            record.offense.trim().isEmpty
                ? 'Offense details not provided'
                : record.offense,
            style: const TextStyle(fontSize: 12, color: Colors.white),
          ),
          gap(9),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              badge(
                record.severity.trim().isEmpty
                    ? 'SEVERITY NOT PROVIDED'
                    : '${record.severity.toUpperCase()} OFFENSE',
                amber,
              ),
              if (record.department.trim().isNotEmpty)
                badge(record.department, blue),
            ],
          ),
          gap(10),
          Text(
            'Recorded: ${_dateLabel(record.createdAt)}',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          if (record.requiredMinutes > 0) ...[
            gap(10),
            LinearProgressIndicator(value: progress, color: green),
            gap(5),
            Text(
              '${_minutesLabel(record.approvedMinutes)} approved of '
              '${_minutesLabel(record.requiredMinutes)} assigned',
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
          if (record.feedback.isNotEmpty) ...[
            gap(10),
            for (final feedback in record.feedback)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  feedback,
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
              ),
          ],
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: () => fullRecord(record),
              child: const Text('View details'),
            ),
          ),
        ],
      ),
    );
  }

  String _minutesLabel(int minutes) {
    final safeMinutes = minutes < 0 ? 0 : minutes;
    final hours = safeMinutes ~/ 60;
    final remainder = safeMinutes % 60;
    if (hours == 0) return '$remainder min';
    if (remainder == 0) return '$hours hr';
    return '$hours hr $remainder min';
  }

  Widget badge(String text, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
    decoration: BoxDecoration(
      border: Border.all(color: color),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(text, style: TextStyle(fontSize: 9, color: color)),
  );
  Widget requirement(String title, String value, Color color) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Caption(title, size: 9),
      gap(6),
      Text(value, style: TextStyle(color: color, fontSize: 10)),
    ],
  );
  Widget recordMeta(IconData icon, String title, String value) => Row(
    children: [
      Icon(icon, color: muted, size: 18),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Caption(title, size: 11), Caption(value, size: 11)],
        ),
      ),
    ],
  );

  void fullRecord([MobileRecord? selected]) {
    final displayedRecords = selected == null
        ? [
            ...activeViolations,
            ...violationRecords.where(
              (record) => record.status.toLowerCase() != 'active',
            ),
          ]
        : [selected];

    details(
      'Violation record',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (displayedRecords.isEmpty)
            const Caption('No violation records are available.')
          else ...[
            for (final record in displayedRecords) ...[
              if (_isLocked(record))
                Caption(
                  '${record.number} is locked until ${serviceRecord?.number ?? 'the active violation'} is completed.',
                )
              else ...[
                heading(record.number),
                row('Offense', record.offense),
                row('Severity', record.severity),
                row('Status', record.status),
                row('Recorded', _dateLabel(record.createdAt)),
                row('Last updated', _dateLabel(record.updatedAt)),
                row('Department', record.department),
                row('Supervisor', record.supervisor),
                row('Assigned service', '${record.requiredMinutes / 60} hours'),
                row('Approved service', '${record.approvedMinutes / 60} hours'),
                if (record.feedback.isNotEmpty) ...[
                  gap(),
                  heading('FEEDBACK'),
                  for (final item in record.feedback) Caption(item),
                ],
                if (record != displayedRecords.last) const Divider(height: 28),
              ],
            ],
          ],
        ],
      ),
    );
  }

  String _dateLabel(DateTime? value) => value == null
      ? 'Not available'
      : MaterialLocalizations.of(context).formatMediumDate(value.toLocal());

  List<Widget> service() {
    final record = serviceRecord;
    final serviceError = widget.state.recordsError ?? widget.state.loadError;
    return [
      if (serviceError != null)
        PortalCard(
          padding: 16,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                serviceError,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () async {
                    if (widget.state.loadError != null) {
                      await widget.state.reload();
                    } else {
                      await widget.state.refreshRecords();
                    }
                    if (mounted) setState(() {});
                  },
                  child: const Text('Retry'),
                ),
              ),
            ],
          ),
        ),
      if (widget.state.recordsLoaded &&
          serviceError == null &&
          !studentIdConfirmed)
        PortalCard(
          padding: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading('CONFIRM YOUR STUDENT ID'),
              gap(8),
              const Caption(
                'Confirm your Student ID to load your assigned community service record and enable attendance.',
                size: 11,
              ),
              gap(12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => _confirmStudentIdDialog(),
                  child: const Text('Confirm Student ID'),
                ),
              ),
            ],
          ),
        ),
      if (widget.state.recordsLoaded &&
          serviceError == null &&
          !studentIdConfirmed)
        gap(),
      if (record != null) ...[
        if (blockedByPriorViolation != null)
          PortalCard(
            padding: 16,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: amber,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Violation ${blockedByPriorViolation} must be completed before community service can be recorded for the next violation.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: amber,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Caption(
                  'Time-in/time-out capture is disabled until the earlier violation is resolved.',
                  size: 10,
                ),
              ],
            ),
          ),
        PortalCard(
          padding: 22.5,
          radius: 17,
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(child: heading('Deployment')),
                  const Text(
                    'Monitored by:',
                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              gap(12),
              Row(
                children: [
                  Expanded(
                    flex: 6,
                    child: Text(
                      record.department.isEmpty
                          ? 'Not assigned'
                          : record.department,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    flex: 5,
                    child: Text(
                      record.supervisor.isEmpty
                          ? 'Not assigned'
                          : record.supervisor,
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        gap(22),
        pair(attendanceCard(true), attendanceCard(false)),
        gap(),
        if (timeIn != null) ...[
          PortalCard(
            padding: 12,
            child: Text(
              timeOut == null
                  ? 'Time-in recorded. Time out when your shift ends.'
                  : 'Attendance status: ${currentAttendance?.status ?? 'pending'}.',
              style: const TextStyle(color: amber, fontSize: 11),
            ),
          ),
          gap(),
        ],
        LayoutBuilder(
          builder: (_, c) {
            final dailyCard = ProgressCard(
              title: 'Daily',
              hours: daily,
              total: dailyTarget,
              compact: true,
            );
            final albumCard = PortalCard(
              padding: 0,
              radius: 17,
              glow: true,
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Documentation',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 17),
                    child: Icon(
                      Icons.medical_services_outlined,
                      color: green,
                      size: 38,
                    ),
                  ),
                  const Divider(height: 1, color: Color(0xFF555867)),
                  TextButton(
                    onPressed: album,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 34),
                    ),
                    child: const Text(
                      'View Album',
                      style: TextStyle(
                        fontSize: 9,
                        color: blue,
                        decoration: TextDecoration.underline,
                        decorationColor: blue,
                      ),
                    ),
                  ),
                ],
              ),
            );
            return c.maxWidth < 330 || expandedText
                ? Column(children: [dailyCard, gap(), albumCard])
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 67,
                        child: ProgressCard(
                          title: 'Daily',
                          hours: daily,
                          total: dailyTarget,
                          compact: true,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Expanded(flex: 33, child: albumCard),
                    ],
                  );
          },
        ),
        gap(),
        ProgressCard(title: 'Overall', hours: approved, total: assigned),
      ],
      if (record == null && serviceError == null && studentIdConfirmed)
        const PortalCard(
          padding: 20,
          child: Center(
            child: Caption('No active violation is assigned to this account.'),
          ),
        ),
    ];
  }

  Widget attendanceCard(bool entering) {
    final time = entering ? timeIn : timeOut;
    final blocked = serviceRecord == null || widget.state.recordsError != null;
    final enabled =
        !blocked &&
        (entering ? timeIn == null : timeIn != null && timeOut == null) &&
        !cameraBusy;
    final action = enabled ? () => capture(entering) : null;
    return PortalCard(
      padding: 15,
      radius: 17,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            time == null ? 'N/A' : '${time.month}/${time.day}/${time.year}',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          gap(6),
          Text(
            time == null
                ? entering
                      ? 'N/A'
                      : 'N/A'
                : TimeOfDay.fromDateTime(time).format(context),
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          gap(6),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: action,
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    height: 18,
                    decoration: BoxDecoration(
                      color: const Color(0xFF818181),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(
                      time == null ? Icons.camera_alt_outlined : Icons.check,
                      size: 16,
                      color: Colors.black,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: FilledButton(
                  onPressed: action,
                  style: FilledButton.styleFrom(
                    backgroundColor: entering
                        ? const Color(0xFF087500)
                        : Colors.red,
                    disabledBackgroundColor: entering
                        ? const Color(0xFF30562D)
                        : const Color(0xFF9B1818),
                    disabledForegroundColor: Colors.white54,
                    minimumSize: const Size(0, 18),
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontFamily: 'Montserrat',
                      fontWeight: FontWeight.w600,
                      fontSize: 10,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  child: Text(entering ? 'Time in' : 'Time out'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void album() {
    final entries = serviceRecord?.attendance ?? const <MobileAttendance>[];
    details(
      'Attendance album',
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!entries.any(
            (entry) => entry.hasTimeInPhoto || entry.hasTimeOutPhoto,
          ))
            const Caption(
              'Attendance photos appear here after they are uploaded.',
            ),
          for (final entry in entries)
            if (entry.hasTimeInPhoto || entry.hasTimeOutPhoto) ...[
              Text(_dateLabel(entry.timeIn)),
              if (entry.hasTimeInPhoto)
                FutureBuilder<Uint8List>(
                  future: api.attendancePhoto(entry.id, 'in'),
                  builder: (context, snapshot) {
                    final bytes = snapshot.data;
                    if (snapshot.hasError) {
                      return const Caption('Unable to load the time-in photo.');
                    }
                    if (bytes == null) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return Image.memory(bytes, fit: BoxFit.contain);
                  },
                ),
              if (entry.hasTimeOutPhoto)
                FutureBuilder<Uint8List>(
                  future: api.attendancePhoto(entry.id, 'out'),
                  builder: (context, snapshot) {
                    final bytes = snapshot.data;
                    if (snapshot.hasError) {
                      return const Caption(
                        'Unable to load the time-out photo.',
                      );
                    }
                    if (bytes == null) {
                      return const Padding(
                        padding: EdgeInsets.all(12),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    return Image.memory(bytes, fit: BoxFit.contain);
                  },
                ),
              if (entry.reviewNote.isNotEmpty) Caption(entry.reviewNote),
              const Divider(height: 28),
            ],
        ],
      ),
    );
  }

  List<Widget> journal() => [
    Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Container(
        padding: const EdgeInsets.fromLTRB(32, 26, 32, 14),
        decoration: BoxDecoration(
          border: Border.all(color: const Color(0xFF170084), width: 1.5),
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF002719),
              Color(0xFF004309),
              Color(0xFF050D1D),
              Color(0xFF050D1D),
            ],
            stops: [0, .22, .44, 1],
          ),
        ),
        child: Column(
          children: [
            const Text(
              'Modules unlock based on approved service hours',
              style: TextStyle(color: Color(0xFFBEDBC4), fontSize: 10.5),
            ),
            gap(32),
            for (var i = 0; i < 4; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == 3 ? 0 : 15),
                child: Semantics(
                  label: i == 0 ? 'Module 1' : 'Module ${i + 1}, locked',
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: i == 0 ? 0 : 5,
                            sigmaY: i == 0 ? 0 : 5,
                          ),
                          child: ExcludeSemantics(
                            excluding: i > 0,
                            child: IgnorePointer(
                              ignoring: i > 0,
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 23,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  gradient: const RadialGradient(
                                    center: Alignment(0, -.4),
                                    radius: .8,
                                    colors: [
                                      Color(0xFF114F18),
                                      Color(0xFF153B20),
                                      Color(0xFF182026),
                                    ],
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      'Module ${i + 1}',
                                      style: const TextStyle(
                                        fontSize: 34,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    gap(18),
                                    const Text(
                                      'Pre-program expectation',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF808D8A),
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    gap(32),
                                    if (i == 0 && journalSubmitted) ...[
                                      const Text(
                                        'Awaiting supervisor verification',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 10,
                                          color: amber,
                                        ),
                                      ),
                                      gap(),
                                    ],
                                    OutlinedButton(
                                      onPressed: i > 0
                                          ? null
                                          : journalSubmitted
                                          ? viewJournal
                                          : editJournal,
                                      style: OutlinedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFF0B0D37,
                                        ),
                                        minimumSize: const Size(120, 36),
                                        disabledForegroundColor: blue,
                                        side: const BorderSide(color: electric),
                                      ),
                                      child: Text(
                                        i == 0 && journalSubmitted
                                            ? 'View submission'
                                            : 'Answer Now',
                                        style: const TextStyle(
                                          color: blue,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (i > 0)
                        const ExcludeSemantics(
                          child: Icon(
                            Icons.lock_outline_rounded,
                            color: Colors.white,
                            size: 80,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  ];

  void viewJournal() => details(
    'Module 1 submission',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Awaiting supervisor verification',
          style: TextStyle(color: Color(0xFFFFC04A)),
        ),
        row('Tasks completed', taskDraft),
        row('Reported hours', hoursDraft),
        row('Reflection', reflectionDraft),
        const Caption(
          'Reported journal hours do not change CVU-approved attendance hours.',
        ),
      ],
    ),
  );

  Future<void> editJournal() async {
    final tasks = TextEditingController(text: taskDraft),
        hours = TextEditingController(text: hoursDraft),
        reflection = TextEditingController(text: reflectionDraft);
    final form = GlobalKey<FormState>();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            22,
            0,
            22,
            MediaQuery.viewInsetsOf(sheet).bottom + 24,
          ),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                heading('Module 1 · Duty Journal'),
                const SizedBox(height: 16),
                TextFormField(
                  controller: tasks,
                  minLines: 3,
                  maxLines: 5,
                  decoration: const InputDecoration(
                    labelText: 'Completed tasks',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Describe your completed tasks'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: hours,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Hours completed',
                  ),
                  validator: (v) {
                    final n = double.tryParse(v ?? '');
                    return n == null || !n.isFinite || n <= 0 || n > dailyTarget
                        ? 'Enter hours greater than 0 and up to 8'
                        : null;
                  },
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: reflection,
                  minLines: 4,
                  maxLines: 8,
                  decoration: const InputDecoration(
                    labelText: 'Reflection',
                    hintText: 'What did you learn, and how will it shape your conduct?',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Write your reflection'
                      : null,
                ),
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: () async {
                    if (form.currentState?.validate() != true) return;
                    final record = serviceRecord;
                    if (record != null) {
                      final result = await api.journal(
                        assignmentId: record.id,
                        module: 1,
                        answer:
                            'Tasks completed: ${tasks.text.trim()}\n'
                            'Reported hours: ${hours.text.trim()}\n\n'
                            'Reflection: ${reflection.text.trim()}',
                      );
                      if (!mounted) return;
                      if (!result.ok) {
                        notice(
                          context,
                          result.message ?? 'Unable to submit the journal.',
                        );
                        return;
                      }
                      await widget.state.refreshRecords();
                      if (!mounted) return;
                    } else {
                      notice(
                        context,
                        'No active violation is assigned to this account.',
                      );
                      return;
                    }
                    if (!mounted || !sheet.mounted) return;
                    setState(() {
                      taskDraft = tasks.text.trim();
                      hoursDraft = hours.text.trim();
                      reflectionDraft = reflection.text.trim();
                      journalSubmitted = true;
                    });
                    Navigator.pop(sheet);
                    notice(
                      context,
                      'Journal submitted for supervisor verification.',
                    );
                  },
                  child: const Text('Submit for supervisor verification'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() {
                      taskDraft = tasks.text;
                      hoursDraft = hours.text;
                      reflectionDraft = reflection.text;
                    });
                    Navigator.pop(sheet);
                  },
                  child: const Text('Save draft'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    tasks.dispose();
    hours.dispose();
    reflection.dispose();
  }

  List<Widget> profile() => [
    PortalCard(
      padding: 21,
      child: Column(
        children: [
          gap(13),
          LayoutBuilder(
            builder: (_, c) => c.maxWidth < 300 || expandedText
                ? Column(children: [avatar(136), gap(16), profileSummary()])
                : Row(
                    children: [
                      avatar(136),
                      const SizedBox(width: 21),
                      Expanded(child: profileSummary()),
                    ],
                  ),
          ),
          gap(24),
          Wrap(
            spacing: 23,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: profilePhotoBusy ? null : changePhoto,
                icon: profilePhotoBusy
                    ? const SizedBox.square(
                        dimension: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_a_photo_outlined, size: 16),
                label: Text(
                  profilePhotoBusy ? 'Saving...' : 'Change Photo',
                  style: const TextStyle(fontSize: 10),
                ),
              ),
              if (violationRecords.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFBD0000),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: Color(0xFFFF817A),
                        size: 15,
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'Active Violation',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFFFF817A),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          gap(7),
        ],
      ),
    ),
    gap(12),
    PortalCard(
      padding: 30,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('PERSONAL INFORMATION'),
          gap(13),
          row('Full Name', profileName),
          row(
            'University Email',
            profileEmail.isNotEmpty ? profileEmail : 'Not provided',
          ),
          row(
            'Mobile Number',
            profilePhone.isNotEmpty ? profilePhone : 'Not provided',
          ),
          row('Address', 'Not provided'),
          const Divider(thickness: 2),
          gap(7),
          Center(
            child: OutlinedButton(
              onPressed: editProfile,
              child: const Text('EDIT INFORMATION'),
            ),
          ),
        ],
      ),
    ),
    gap(12),
    PortalCard(
      padding: 29,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('ACADEMIC INFORMATION'),
          gap(21),
          row(
            'Program',
            profileCourse.isNotEmpty ? profileCourse : 'Not provided',
          ),
          row(
            'Year Level',
            profileYearLevel.isNotEmpty ? profileYearLevel : 'Not provided',
          ),
          row(
            'Academic Year',
            academicYear.isEmpty ? 'Not provided' : academicYear,
          ),
          row('Semester', semester.isNotEmpty ? semester : 'Not provided'),
          const Divider(thickness: 2),
          gap(7),
          const Caption('Academic information is read only.', size: 10.5),
        ],
      ),
    ),
    gap(12),
    PortalCard(
      padding: 30,
      glow: true,
      child: Column(
        children: [
          heading('Record History'),
          gap(34),
          if (violationRecords.isNotEmpty) ...[
            for (var record in violationRecords)
              InkWell(
                onTap: () => fullRecord(),
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    children: [
                      Expanded(child: Caption(record.number, size: 11)),
                      Text(
                        record.offense.isNotEmpty
                            ? record.offense
                            : 'Minor Offense',
                        style: TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
          ] else ...[
            const Caption('No violation records on file.', size: 11),
          ],
          const SizedBox(height: 202),
        ],
      ),
    ),
  ];
  Widget profileSummary() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        profileName,
        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
      ),
      gap(9),
      Caption(
        '${profileCourse.isNotEmpty ? profileCourse : ''} · ${profileYearLevel.isNotEmpty ? profileYearLevel : ''}',
        size: 10.5,
      ),
      gap(6),
      Caption('Student ID: ${profileStudentId}', size: 10.5),
      gap(13),
      const SizedBox(width: 127, child: Divider(thickness: 2)),
      gap(13),
      Caption(
        '${academicYear.isNotEmpty ? academicYear : ''} · ${semester.isNotEmpty ? semester : ''}',
        size: 9.5,
      ),
    ],
  );

  Future<void> editProfile() async {
    final canSetStudentId = profileStudentId.trim().isEmpty;
    final controllers = [
      profileName,
      profilePhone,
      if (canSetStudentId) '',
    ].map((text) => TextEditingController(text: text)).toList();
    final labels = [
      'Full name',
      'Mobile number',
      if (canSetStudentId) 'Student ID',
    ];
    final form = GlobalKey<FormState>();
    await showDialog<void>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Edit information'),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < labels.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: TextFormField(
                      controller: controllers[i],
                      decoration: InputDecoration(
                        labelText: i == 0 ? '${labels[i]} *' : labels[i],
                      ),
                      validator: (v) {
                        if (i == 0 && (v == null || v.trim().isEmpty)) {
                          return '${labels[i]} is required';
                        }
                        if (canSetStudentId &&
                            i == 2 &&
                            (v == null || v.trim().isEmpty)) {
                          return 'Student ID is required';
                        }
                        return null;
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (form.currentState?.validate() != true) return;
              Navigator.pop(dialog);
              final result = await api.updateProfile(
                name: controllers[0].text.trim(),
                email: profileEmail,
                phone: controllers[1].text.trim(),
                studentId: canSetStudentId ? controllers[2].text.trim() : null,
                course: profileCourse,
                yearLevel: profileYearLevel,
              );
              if (!mounted) return;
              if (result.ok) {
                widget.state.profile = result;
                widget.state.update();
                setState(() {});
                notice(context, 'Profile updated.');
              } else {
                notice(context, result.error ?? 'Unable to update profile.');
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 300));
    for (final controller in controllers) {
      controller.dispose();
    }
  }

  List<Widget> settings() => [
    PortalCard(
      padding: 29,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('NOTIFICATION PREFERENCES'),
          gap(31),
          for (var i = 0; i < 2; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(
                    [Icons.notifications_none_rounded, Icons.mail_outline][i],
                    size: 30,
                  ),
                  const SizedBox(width: 23),
                  Expanded(
                    child: Text(
                      ['In-app alerts', 'Email alerts'][i],
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  SizedBox(
                    width: 38,
                    height: 28,
                    child: Transform.scale(
                      scale: .7,
                      child: Switch(
                        value: i == 0
                            ? widget.state.profile?.inAppNotifications ?? true
                            : widget.state.profile?.emailNotifications ?? true,
                        activeThumbColor: Colors.white,
                        activeTrackColor: electric,
                        trackOutlineColor: const WidgetStatePropertyAll(
                          Colors.transparent,
                        ),
                        onChanged: updatingPreferences
                            ? null
                            : (value) => _savePreferences(
                                inApp: i == 0 ? value : null,
                                email: i == 1 ? value : null,
                              ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  Text(
                    (i == 0
                            ? widget.state.profile?.inAppNotifications ?? true
                            : widget.state.profile?.emailNotifications ?? true)
                        ? 'ON'
                        : 'OFF',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (i < 1) const Divider(),
          ],
          gap(8),
        ],
      ),
    ),
    gap(12),
    PortalCard(
      padding: 29,
      glow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading('ACCOUNT SECURITY'),
          gap(42),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.lock_outline, size: 27),
              const SizedBox(width: 20),
              Expanded(
                child: Wrap(
                  spacing: 13,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text('Password', style: TextStyle(fontSize: 15)),
                  ],
                ),
              ),
            ],
          ),
          gap(13),
          const Divider(),
          gap(11),
          Row(
            children: [
              const Icon(Icons.shield_outlined, size: 25),
              const SizedBox(width: 20),
              const Expanded(
                child: Text(
                  'Two-step verification',
                  style: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                value: profileTwoFactor ?? false,
                onChanged: updatingPreferences
                    ? null
                    : (value) => _savePreferences(twoFactor: value),
              ),
            ],
          ),
          gap(65),
          Center(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: _changePassword,
                  child: const Text('CHANGE PASSWORD'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ];

  Future<void> _savePreferences({
    bool? email,
    bool? inApp,
    bool? twoFactor,
  }) async {
    if (updatingPreferences) return;
    setState(() => updatingPreferences = true);
    final result = await api.updateSettings(
      emailNotifications: email,
      inAppNotifications: inApp,
      twoFactor: twoFactor,
    );
    if (!mounted) return;
    if (result.ok) {
      final refreshed = await api.profile();
      if (!mounted) return;
      if (refreshed.ok) widget.state.profile = refreshed;
      notice(context, 'Settings saved.');
    } else {
      notice(context, result.message ?? 'Unable to save settings.');
    }
    setState(() => updatingPreferences = false);
  }

  Future<void> _changePassword() async {
    final current = TextEditingController();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    final form = GlobalKey<FormState>();
    String? error;
    var busy = false;
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialog) => StatefulBuilder(
        builder: (dialog, refresh) => AlertDialog(
          title: const Text('Change password'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: current,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Current password *',
                  ),
                  validator: (value) => value == null || value.isEmpty
                      ? 'Enter your current password.'
                      : null,
                ),
                gap(12),
                TextFormField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'New password *',
                  ),
                  validator: (value) => (value?.length ?? 0) < 10
                      ? 'Enter at least 10 characters.'
                      : null,
                ),
                gap(12),
                TextFormField(
                  controller: confirmation,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm new password *',
                  ),
                  validator: (value) =>
                      value != password.text ? 'Passwords must match.' : null,
                ),
                if (error != null) ...[
                  gap(),
                  Text(
                    error ?? 'Unable to update settings.',
                    style: TextStyle(color: Theme.of(dialog).colorScheme.error),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(dialog),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (form.currentState?.validate() != true) return;
                      refresh(() {
                        busy = true;
                        error = null;
                      });
                      final result = await api.updateSettings(
                        currentPassword: current.text,
                        password: password.text,
                        passwordConfirmation: confirmation.text,
                      );
                      if (!dialog.mounted) return;
                      if (result.ok) {
                        Navigator.pop(dialog, true);
                      } else {
                        refresh(() {
                          busy = false;
                          error = result.message;
                        });
                      }
                    },
              child: Text(busy ? 'Saving...' : 'Save'),
            ),
          ],
        ),
      ),
    );
    if (changed == true && mounted) notice(context, 'Password changed.');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    current.dispose();
    password.dispose();
    confirmation.dispose();
  }
}
