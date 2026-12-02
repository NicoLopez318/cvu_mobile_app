import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'api.dart';
import 'auth.dart';
import 'model.dart';
import 'style.dart';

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

class _PortalState extends State<Portal> {
  int page = 0;
  bool overall = false, cameraBusy = false;
  String? profilePhoto;
  String? inPhoto, outPhoto;
  DateTime? timeIn, timeOut;
  bool journalSubmitted = false;
  String taskDraft = '', hoursDraft = '', reflectionDraft = '';
  static const approved = 14, assigned = 20, daily = 6, dailyTarget = 8;

  String get profileName => widget.state.profile?.name ?? 'Student';
  String get profileEmail => widget.state.profile?.email ?? '';
  String get profileStudentId =>
      widget.state.profile?.studentId ?? widget.studentId;
  String get profileCourse => widget.state.profile?.course ?? '';
  String get profileYearLevel => widget.state.profile?.yearLevel ?? '';
  String get profileOrganization =>
      widget.state.profile?.organization ?? '';
  int get profileXP => widget.state.profile?.xp ?? 0;
  String? get profileAvatar => widget.state.profile?.avatar;
  String? get profileUpdatedAt => widget.state.profile?.updatedAt;
  bool? get profileTwoFactor => widget.state.profile?.twoFactor;

  List<MobileRecord> get violationRecords =>
      widget.state.records?.records ?? const [];
  bool get studentIdConfirmed =>
      widget.state.records?.studentIdConfirmed ?? false;

  List<MobileEvent> get eventList => widget.state.events?.events ?? const [];

  void go(int index) => setState(() => page = index);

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
    if (cameraBusy) return;
    if (kIsWeb || !Platform.isAndroid) {
      notice(context, 'Live attendance capture is available on Android.');
      return;
    }
    setState(() => cameraBusy = true);
    try {
      final result = await const MethodChannel('cvu/device')
          .invokeMapMethod<String, dynamic>('capturePhoto');
      if (!mounted || result == null) return;
      setState(() {
        if (entering) {
          inPhoto = result['path'] as String;
          timeIn = DateTime.now();
        } else {
          outPhoto = result['path'] as String;
          timeOut = DateTime.now();
        }
      });
      if (mounted) {
        notice(
          context,
          entering ? 'Time-in photo saved for this session.' : 'Attendance submitted for CVU review. Approved hours remain unchanged.',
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
    } finally {
      if (mounted) setState(() => cameraBusy = false);
    }
  }

  Future<void> changePhoto() async {
    if (kIsWeb || !Platform.isAndroid) {
      notice(context, 'Profile photo selection is available on Android.');
      return;
    }
    try {
      final result = await const MethodChannel('cvu/device')
          .invokeMapMethod<String, dynamic>('pickDocument');
      if (!mounted || result == null) return;
      if (!RegExp(
        r'\.(jpg|jpeg|png)$',
        caseSensitive: false,
      ).hasMatch(result['name'] as String)) {
        notice(context, 'Choose a JPG or PNG profile photo.');
        return;
      }
      setState(() => profilePhoto = result['path'] as String);
    } on PlatformException catch (e) {
      if (mounted) notice(context, e.message ?? 'Unable to select a photo.');
    } on MissingPluginException {
      if (mounted) {
        notice(context, 'Restart the Android app to load photo selection.');
      }
    }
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
              leading: const Icon(Icons.logout, color: Colors.red, size: 34),
              title: const Text('Log out', style: TextStyle(color: Colors.red)),
              onTap: () async {
                await api.logout();
                if (!mounted) return;
                Navigator.of(context).pushAndRemoveUntil(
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
  Widget avatar(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: electric),
      boxShadow: [
        BoxShadow(color: electric.withValues(alpha: .4), blurRadius: 20),
      ],
    ),
    child: ClipOval(
      child: profilePhoto == null
          ? (profileAvatar != null && profileAvatar!.isNotEmpty
              ? Image.network(profileAvatar!, fit: BoxFit.cover)
              : Image.asset('assets/ui/franco.png', fit: BoxFit.cover))
          : Image.file(File(profilePhoto!), fit: BoxFit.cover),
    ),
  );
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
          '70%',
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
                    const Caption('BSIT - 3rd Year', size: 10.5),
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
              labelIcon(Icons.calendar_month, 'AY 2026–2027', size: 9),
              labelIcon(Icons.menu_book, '1st Semester', size: 9),
            ],
          ),
          gap(4),
        ],
      ),
    ),
    gap(),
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
              const Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '1 ACTIVE',
                      style: TextStyle(
                        color: amber,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 5),
                    Caption('Violation\nCV-2026-00021', size: 9),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    gap(),
    pair(
      statCard(
        Row(
          children: [
            circleProgress(),
            const SizedBox(width: 10),
            const Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '70%',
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
                          text: '14',
                          style: TextStyle(
                            color: blue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextSpan(text: ' of 20 hours'),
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
        const Row(
          children: [
            Icon(Icons.check_circle_outline, color: green, size: 54),
            SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '3 OF 12',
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
          ? '6 hours remaining'
          : '2 hours remaining                 Next schedule: Aug 30',
    ),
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
              violationRecords.first.number.isNotEmpty
                  ? violationRecords.first.number
                  : 'CV-2026-00021',
              () => go(1),
            ),
            recordStep(
              Icons.calendar_month_outlined,
              'Community Service',
              '6 hours left · Next: Aug 30',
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

  List<Widget> violations() => [
    PortalCard(
      padding: 5,
      radius: 9,
      glow: true,
      child: Wrap(
        spacing: 10,
        runSpacing: 4,
        children: [
          labelIcon(Icons.school_outlined, profileName, size: 9, color: Colors.white),
          labelIcon(
            Icons.school_outlined,
            'BSIT - 3rd Year',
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
    if (violationRecords.isNotEmpty) ...[
      PortalCard(
        padding: 22,
        bottomPadding: 12,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading('CURRENT RECORD STATUS'),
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
                          badge('MINOR OFFENSE', amber),
                          badge('IN PROGRESS', blue),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            gap(24),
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
                          violationRecords.first.number,
                        ),
                        gap(),
                        recordMeta(
                          Icons.calendar_month,
                          'Date Recorded',
                          violationRecords.first.attendance.isNotEmpty
                              ? violationRecords.first.attendance.first.timeIn != null
                                  ? '${violationRecords.first.attendance.first.timeIn!.month}/${violationRecords.first.attendance.first.timeIn!.day}/${violationRecords.first.attendance.first.timeIn!.year}'
                                  : 'August 20, 2026'
                              : 'August 20, 2026',
                        ),
                        gap(),
                        recordMeta(
                          Icons.schedule,
                          'Last Updated',
                          'August 28, 2026 · 3:42 pm',
                        ),
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: recordMeta(
                            Icons.speaker_notes_outlined,
                            'Record Number',
                            violationRecords.first.number,
                          ),
                        ),
                        Expanded(
                          child: recordMeta(
                            Icons.calendar_month,
                            'Date Recorded',
                            'August 20, 2026',
                          ),
                        ),
                        Expanded(
                          child: recordMeta(
                            Icons.schedule,
                            'Last Updated',
                            'August 28, 2026 · 3:42 pm',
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
    ] else ...[
      const PortalCard(
        padding: 22,
        glow: true,
        child: Center(
          child: Caption('No violation records on file.', size: 12),
        ),
      ),
    ],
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
                      requirement('Assigned', '20 Hours', Colors.white),
                      requirement('Completed', '14 Hours', green),
                      requirement('Remaining', '6 Hours', amber),
                    ],
                  ),
                  gap(17),
                  const Align(
                    alignment: Alignment.centerRight,
                    child: Caption('Next Schedule\nAugust 30, 2026', size: 10),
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
                              color: i == 0 ? Colors.transparent : Colors.grey,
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
                              color: i == 4 ? Colors.transparent : Colors.grey,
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
  ];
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

  void fullRecord() => details(
    'Violation record',
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Caption('Sample record · CV-2026-00021'),
        row('Offense', 'Minor offense — sample conduct policy violation'),
        row(
          'Assigned requirements',
          '20 hours community service\nDuty Journal\nCVU final verification',
        ),
        heading('STATUS HISTORY'),
        row('August 20', 'Offense recorded'),
        row('August 21', 'Deliberation completed'),
        row('August 22', 'Service assigned to IT Department'),
        row('August 28', '14 approved hours · In progress'),
      ],
    ),
  );

  List<Widget> service() => [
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
              const Expanded(
                flex: 6,
                child: Text(
                  'IT DEPARTMENT',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              const Flexible(
                flex: 5,
                child: Text(
                  'Juan Dela Cruz',
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
              ? 'Time-in captured. Time-out is required to submit attendance.'
              : 'Attendance pending CVU approval.',
          style: const TextStyle(color: amber, fontSize: 11),
        ),
      ),
      gap(),
    ],
    LayoutBuilder(
      builder: (_, c) {
        final dailyCard = const ProgressCard(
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
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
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
                style: TextButton.styleFrom(minimumSize: const Size(44, 34)),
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
                  const Expanded(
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
    const ProgressCard(title: 'Overall', hours: approved, total: assigned),
  ];

  Widget attendanceCard(bool entering) {
    final time = entering ? timeIn : timeOut;
    final enabled =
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
            time == null
                ? 'March 18, 2026'
                : '${time.month}/${time.day}/${time.year}',
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600),
          ),
          gap(6),
          Text(
            time == null
                ? entering
                      ? '8:00 AM'
                      : '4:00 PM'
                : TimeOfDay.fromDateTime(time).format(context),
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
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

  void album() => details(
    'Attendance album',
    Column(
      children: [
        if (inPhoto == null && outPhoto == null)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              children: [
                Icon(Icons.photo_library_outlined, size: 54, color: muted),
                SizedBox(height: 14),
                Caption(
                  'No attendance photos yet. Use the live camera when you time in and time out.',
                ),
              ],
            ),
          ),
        if (inPhoto != null) ...[
          const Text('Time-in'),
          const SizedBox(height: 10),
          Image.file(File(inPhoto!), fit: BoxFit.contain),
          const SizedBox(height: 16),
        ],
        if (outPhoto != null) ...[
          const Text('Time-out'),
          const SizedBox(height: 10),
          Image.file(File(outPhoto!), fit: BoxFit.contain),
        ],
      ],
    ),
  );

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
                  onPressed: () {
                    if (!form.currentState!.validate()) return;
                    setState(() {
                      taskDraft = tasks.text.trim();
                      hoursDraft = hours.text.trim();
                      reflectionDraft = reflection.text.trim();
                      journalSubmitted = true;
                    });
                    Navigator.pop(sheet);
                    notice(
                      context,
                      'Submission marked pending supervisor verification for this preview.',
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
                onPressed: changePhoto,
                icon: const Icon(Icons.add_a_photo_outlined, size: 16),
                label: const Text(
                  'Change Photo',
                  style: TextStyle(fontSize: 10),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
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
          row('University Email', profileEmail.isNotEmpty ? profileEmail : 'Not provided'),
          row('Mobile Number', 'Not provided'),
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
          row('Program', profileCourse.isNotEmpty ? profileCourse : 'Not provided'),
          row('Year Level', profileYearLevel.isNotEmpty ? profileYearLevel : 'Not provided'),
          row('Academic Year', '2026–2027'),
          row('Semester', '1st Semester'),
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
                      Text(record.offense.isNotEmpty ? record.offense : 'Minor Offense', style: TextStyle(fontSize: 11)),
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
      Caption('${profileCourse.isNotEmpty ? profileCourse : 'BS Information technology'} · ${profileYearLevel.isNotEmpty ? profileYearLevel : '3rd year'}', size: 10.5),
      gap(6),
      Caption('Student ID: ${profileStudentId}', size: 10.5),
      gap(13),
      const SizedBox(width: 127, child: Divider(thickness: 2)),
      gap(13),
      const Caption('AY 2026–2027 · 1st Semester', size: 9.5),
    ],
  );

  Future<void> editProfile() async {
    final controllers = [
      profileName,
      profileEmail,
      'Not provided',
      'Not provided',
    ].map((text) => TextEditingController(text: text)).toList();
    final labels = [
      'Full name',
      'University email',
      'Mobile number',
      'Address',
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
                      decoration: InputDecoration(labelText: labels[i]),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) {
                          return '${labels[i]} is required';
                        }
                        if (i == 1 &&
                            !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$')
                                .hasMatch(v.trim())) {
                          return 'Enter a valid email address';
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
            onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(dialog);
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
          for (var i = 0; i < 3; i++) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(
                    [
                      Icons.notifications_none_rounded,
                      Icons.chat_outlined,
                      Icons.mail_outline,
                    ][i],
                    size: 30,
                  ),
                  const SizedBox(width: 23),
                  Expanded(
                    child: Text(
                      [
                        'Violation status updates',
                        'SMS alerts',
                        'Email alerts',
                      ][i],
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
                        value: true,
                        activeThumbColor: Colors.white,
                        activeTrackColor: electric,
                        trackOutlineColor: const WidgetStatePropertyAll(
                          Colors.transparent,
                        ),
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                  const SizedBox(width: 7),
                  const Text(
                    'ON',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (i < 2) const Divider(),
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
                    Caption(
                      'Last changed ${profileUpdatedAt != null ? profileUpdatedAt!.substring(0, 10) : 'Not available'}',
                      size: 10.5,
                    ),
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
              Text(
                profileTwoFactor == true ? 'ENABLED' : 'DISABLED',
                style: TextStyle(color: profileTwoFactor == true ? green : muted, fontSize: 10.5),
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
                  onPressed: () => details(
                    'Change password',
                    const Text(
                      'Password changes require a connected account service. The displayed last-changed date is sample data.',
                    ),
                  ),
                  child: const Text('CHANGE PASSWORD'),
                ),
                OutlinedButton(
                  onPressed: () => details(
                    'Manage security',
                    const Text(
                      'The enabled status is a design preview. Two-step verification and session management require connected account services.',
                    ),
                  ),
                  child: const Text('MANAGE SECURITY'),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  ];
}
