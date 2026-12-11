import 'package:material_ui/material_ui.dart';

const background = Color(0xFF0A1325);
const profileBackground = Color(0xFF0C1120);
const blue = Color(0xFF005BFF);
const electric = Color(0xFF1300FF);
const orange = Color(0xFFFF6A00);
const amber = Color(0xFFD58E20);
const green = Color(0xFF0BC900);
const muted = Color(0xFFB8BFCE);

String initialsForName(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  final selected = parts.length == 1
      ? [parts.first]
      : [parts.first, parts.last];
  return selected
      .map((part) => String.fromCharCode(part.runes.first).toUpperCase())
      .join();
}

final cvuTheme = ThemeData(
  brightness: Brightness.dark,
  useMaterial3: true,
  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
  fontFamily: 'Montserrat',
  scaffoldBackgroundColor: background,
  colorScheme: ColorScheme.fromSeed(
    seedColor: blue,
    brightness: Brightness.dark,
  ),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(fontSize: 12, height: 1.3, color: Colors.white),
  ),
  appBarTheme: const AppBarTheme(
    backgroundColor: Color(0xFF080E1B),
    surfaceTintColor: Colors.transparent,
  ),
  dividerTheme: const DividerThemeData(color: Color(0xFF242839), thickness: 1),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: blue,
      foregroundColor: Colors.white,
      minimumSize: const Size(44, 32),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      textStyle: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 11,
        fontWeight: FontWeight.w600,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: blue,
      side: const BorderSide(color: electric),
      minimumSize: const Size(44, 28),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      textStyle: const TextStyle(
        fontFamily: 'Montserrat',
        fontSize: 10,
        fontWeight: FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: Colors.white.withValues(alpha: .025),
    hintStyle: const TextStyle(color: muted, fontSize: 13),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
  ),
);

class PortalCard extends StatelessWidget {
  const PortalCard({
    super.key,
    required this.child,
    this.padding = 20,
    this.bottomPadding,
    this.glow = false,
    this.gradient,
    this.radius = 23,
  });
  final Widget child;
  final double padding, radius;
  final double? bottomPadding;
  final bool glow;
  final Gradient? gradient;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    decoration: BoxDecoration(
      color: const Color(0xFF050D1D),
      gradient: gradient,
      borderRadius: BorderRadius.circular(radius),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(
        color: glow ? const Color(0xFF25205C) : const Color(0xFF170084),
        width: .8,
      ),
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          padding + .8,
          padding + .8,
          padding + .8,
          (bottomPadding ?? padding) + .8,
        ),
        child: child,
      ),
    ),
  );
}

class Caption extends StatelessWidget {
  const Caption(this.text, {super.key, this.size = 11, this.color = muted});
  final String text;
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: color,
      fontSize: size < 11 ? 11 : size,
      fontWeight: FontWeight.w500,
      height: 1.45,
      letterSpacing: .1,
    ),
  );
}

class SegmentedProgress extends StatelessWidget {
  const SegmentedProgress({super.key, required this.value, this.height = 18});
  final double value, height;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < 10; i++)
        Expanded(
          child: Container(
            height: height,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: i < (value.clamp(0, 1) * 10).round()
                  ? blue
                  : const Color(0xFF818181),
              borderRadius: BorderRadius.circular(height / 3),
            ),
          ),
        ),
    ],
  );
}

class ProgressCard extends StatelessWidget {
  const ProgressCard({
    super.key,
    required this.title,
    required this.hours,
    required this.total,
    this.footer,
    this.compact = false,
    this.controls,
  });
  final String title;
  final int hours, total;
  final String? footer;
  final bool compact;
  final Widget? controls;

  double get progress => total > 0 ? (hours / total).clamp(0.0, 1.0) : 0;

  @override
  Widget build(BuildContext context) => PortalCard(
    padding: 0,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 21 : 25,
            compact ? 14 : 13,
            compact ? 21 : 34,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: compact ? 11 : 15,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Caption('Hours completed', size: compact ? 10 : 14),
              SizedBox(height: compact ? 8 : 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '$hours / $total HOURS',
                  style: TextStyle(
                    fontSize: compact ? 10 : 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  '${(progress * 100).round()}% COMPLETE',
                  style: TextStyle(
                    fontSize: compact ? 9 : 12,
                    color: blue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              SizedBox(
                height: compact
                    ? 10
                    : controls != null
                    ? 6
                    : 16,
              ),
              SegmentedProgress(value: progress, height: compact ? 12 : 18),
              if (controls != null)
                controls!
              else
                SizedBox(height: compact ? 23 : 34),
            ],
          ),
        ),
        const Divider(height: 1, color: Color(0xFF51545E), thickness: .7),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            footer ?? '${(total - hours).clamp(0, total)} hours remaining',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    ),
  );
}

void notice(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

class WarningMark extends StatelessWidget {
  const WarningMark({super.key, this.size = 60, this.shield = false});
  final double size;
  final bool shield;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    height: size,
    child: CustomPaint(painter: _WarningPainter(shield)),
  );
}

class _WarningPainter extends CustomPainter {
  const _WarningPainter(this.shield);
  final bool shield;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width, size.height);
    final stroke = Paint()
      ..color = amber
      ..style = PaintingStyle.stroke
      ..strokeWidth = .065
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final shape = shield
        ? (Path()
            ..moveTo(.08, .08)
            ..lineTo(.92, .08)
            ..lineTo(.92, .4)
            ..cubicTo(.92, .66, .76, .86, .5, .96)
            ..cubicTo(.24, .86, .08, .66, .08, .4)
            ..close())
        : (Path()
            ..moveTo(.5, .04)
            ..lineTo(.96, .5)
            ..lineTo(.5, .96)
            ..lineTo(.04, .5)
            ..close());
    canvas.drawPath(shape, stroke);
    canvas.drawLine(Offset(.5, shield ? .3 : .29), Offset(.5, .53), stroke);
    canvas.drawCircle(const Offset(.5, .69), .037, Paint()..color = amber);
  }

  @override
  bool shouldRepaint(covariant _WarningPainter oldDelegate) =>
      shield != oldDelegate.shield;
}
