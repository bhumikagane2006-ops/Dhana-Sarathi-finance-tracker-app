import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
// This './' tells Flutter to look exactly in the local folder.
import './screens/auth/language_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint("Firebase Note: $e");
  }
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      // This starts the app on your Language Screen and fixes the 'userName' error
      home: LanguageScreen(userName: "User"),
    );
  }
}