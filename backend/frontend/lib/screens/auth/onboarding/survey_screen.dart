import 'package:flutter/material.dart';

class SurveyScreen extends StatelessWidget {
  const SurveyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Survey Screen")),
      body: const Center(
        child: Text("Output Restored: Survey is Working!"),
      ),
    );
  }
}