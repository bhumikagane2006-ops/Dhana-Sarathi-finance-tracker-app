import 'dart:convert';
import 'package:http/http.dart' as http;

const String baseUrl = 'http://10.0.2.2:3000/api/ai';
// 10.0.2.2 = localhost for Android emulator

class AIService {
  
  // Categorize an expense
  static Future<String> categorizeExpense(String description, double amount) async {
    final response = await http.post(
      Uri.parse('$baseUrl/categorize'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'description': description, 'amount': amount}),
    );
    final data = jsonDecode(response.body);
    return data['category'] ?? 'Other';
  }

  // Get AI comment on spending
  static Future<String> getComment(List expenses, double totalSpent, double budget) async {
    final response = await http.post(
      Uri.parse('$baseUrl/comment'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'expenses': expenses, 'totalSpent': totalSpent, 'budget': budget}),
    );
    final data = jsonDecode(response.body);
    return data['comment'] ?? 'Keep tracking your expenses!';
  }

  // Get finance weather forecast
  static Future<Map> getWeather(double expenses, double income, List upcomingBills) async {
    final response = await http.post(
      Uri.parse('$baseUrl/weather'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'expenses': expenses, 'income': income, 'upcomingBills': upcomingBills}),
    );
    final data = jsonDecode(response.body);
    return data['weather'] ?? {};
  }
}