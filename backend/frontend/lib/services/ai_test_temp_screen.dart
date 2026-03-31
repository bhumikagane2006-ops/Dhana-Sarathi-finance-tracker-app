import 'package:flutter/material.dart';
import 'gemini_service.dart';

class AiTestScreen extends StatefulWidget {
  const AiTestScreen({super.key});

  @override
  State<AiTestScreen> createState() => _AiTestScreenState();
}

class _AiTestScreenState extends State<AiTestScreen> {
  final GeminiService _gemini = GeminiService();
  final TextEditingController _controller = TextEditingController();
  String _result = "Result will appear here...";
  bool _isLoading = false;

  void _analyzeSms() async {
    setState(() => _isLoading = true);
    final response = await _gemini.categorizeTransaction(_controller.text);
    setState(() {
      _result = response;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Gemini AI Test")),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            TextField(
              controller: _controller,
              decoration: const InputDecoration(labelText: "Enter sample SMS (e.g. Paid 500 for Pizza)"),
            ),
            const SizedBox(height: 20),
            _isLoading 
              ? const CircularProgressIndicator() 
              : ElevatedButton(onPressed: _analyzeSms, child: const Text("Analyze with Gemini")),
            const SizedBox(height: 40),
            Text("AI Response:", style: TextStyle(fontWeight: FontWeight.bold)),
            Text(_result),
          ],
        ),
      ),
    );
  }
}