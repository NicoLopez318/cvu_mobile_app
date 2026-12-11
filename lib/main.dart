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
  bool _restoring = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final signedIn = await api.restoreSession();
    if (!mounted) return;
    setState(() {
      _isSignedIn = signedIn;
      _restoring = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_restoring) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_isSignedIn) {
      return Portal(studentId: state.profile?.studentId ?? '', state: state);
    }
    return AuthPage(state: state);
  }
}
