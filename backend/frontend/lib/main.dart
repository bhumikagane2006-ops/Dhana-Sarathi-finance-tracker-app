import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// Replace 'finance_tracker' with whatever the 'name:' is at the top of your pubspec.yaml
import 'package:finance_tracker/screens/auth/language_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase: $e");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // This is the line that fixes the 'userName' error
      home: LanguageScreen(userName: "User"),
    );
  }
}