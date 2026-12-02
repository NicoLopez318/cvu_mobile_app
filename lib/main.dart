import 'package:material_ui/material_ui.dart';

import 'src/api.dart';
import 'src/auth.dart';
import 'src/model.dart';
import 'src/portal.dart';
import 'src/style.dart';

void main() => runApp(const CvuApp());

class CvuApp extends StatelessWidget {
  const CvuApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'CVU · Character & Values Portal',
    debugShowCheckedModeBanner: false,
    theme: cvuTheme,
    home: const _AppWrapper(),
  );
}

class _AppWrapper extends StatefulWidget {
  const _AppWrapper();
  @override
  State<_AppWrapper> createState() => _AppWrapperState();
}

class _AppWrapperState extends State<_AppWrapper> {
  final state = AppState();
  bool _isSignedIn = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await api.restoreSession();
    _isSignedIn = api.hasSession;
    if (_isSignedIn) {
      await state.load();
    }
    if (!mounted) return;
    if (_isSignedIn && mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => Portal(studentId: state.profile?.studentId ?? '', state: state)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthPage(state: state);
  }
}
