import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'firebase_options.dart';
import 'screens/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: ".env");

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const PeregrinaApp());
}

class PeregrinaApp extends StatelessWidget {
  const PeregrinaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Peregrina',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFFEF6F0),
        fontFamily: 'Georgia',
        useMaterial3: true,
      ),
      home: const WelcomeScreen(),
    );
  }
}
