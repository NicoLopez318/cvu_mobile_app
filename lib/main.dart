import 'package:material_ui/material_ui.dart';

import 'src/auth.dart';
import 'src/style.dart';

void main() => runApp(const CvuApp());

class CvuApp extends StatelessWidget {
  const CvuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CVU · Character & Values Portal',
    debugShowCheckedModeBanner: false,
    theme: cvuTheme,
    home: const AuthPage(),
  );
}
