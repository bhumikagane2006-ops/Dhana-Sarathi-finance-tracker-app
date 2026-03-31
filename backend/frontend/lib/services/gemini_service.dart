import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class GeminiService {
  late final GenerativeModel _model;

  GeminiService() {
    // Pulls your secret key from the .env file
    final apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
    
    // UPDATED: Using 'gemini-1.5-flash-latest' to fix the version error
    _model = GenerativeModel(
      model: 'gemini-1.5-flash-latest', 
      apiKey: apiKey
    );
  }

  Future<String> categorizeTransaction(String smsText) async {
    try {
      final prompt = """
      Extract the amount and category (Food, Transport, Bills, Shopping, or Other) 
      from this SMS: "$smsText". 
      Respond only in this format: Amount: [number], Category: [category].
      """;

      final content = [Content.text(prompt)];
      final response = await _model.generateContent(content);
      
      return response.text ?? "Could not categorize";
    } catch (e) {
      // This will tell us exactly if there's a new error instead of spinning
      return "AI Error: ${e.toString()}";
    }
  }
}