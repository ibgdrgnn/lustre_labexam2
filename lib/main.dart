import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'task_repository.dart';
import 'task_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.repository});
  final TaskRepository? repository;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Lustre_Labexam2',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6355D8)),
      scaffoldBackgroundColor: const Color(0xFFF6F5FB),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      ),
    ),
    home: repository != null
        ? TaskPage(repository: repository!)
        : const _FirebaseStartup(),
  );
}

class _FirebaseStartup extends StatefulWidget {
  const _FirebaseStartup();
  @override
  State<_FirebaseStartup> createState() => _FirebaseStartupState();
}

class _FirebaseStartupState extends State<_FirebaseStartup> {
  late Future<TaskRepository> _startup = _connect();

  Future<TaskRepository> _connect() async {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final auth = FirebaseAuth.instance;
    final user = auth.currentUser ?? (await auth.signInAnonymously()).user;
    if (user == null) throw StateError('Sign-in did not return a user.');
    return FirestoreTaskRepository(user.uid);
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<TaskRepository>(
    future: _startup,
    builder: (context, snapshot) => TaskPage(
      repository: snapshot.data,
      startupError: snapshot.connectionState == ConnectionState.done
          ? snapshot.error
          : null,
      retryStartup: () => setState(() => _startup = _connect()),
    ),
  );
}
