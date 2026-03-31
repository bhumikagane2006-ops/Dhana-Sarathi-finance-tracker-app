import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'onboarding/survey_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();

  String _selectedCountryCode = "+91";
  String _selectedCurrency = "INR (₹)";

  final List<String> _countryCodes = ["+1", "+44", "+91", "+971", "+61", "+81", "+49"];
  final List<String> _currencies = ["USD (\$)", "INR (₹)", "GBP (£)", "EUR (€)", "AED", "JPY (¥)"];

  final Map<String, int> _countryPhoneLength = {
    '+1':  10,
    '+44': 10,
    '+91': 10,
    '+971': 9,
    '+61': 9,
    '+81': 10,
    '+49': 11,
  };

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveUserToFirebase() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF00C853))),
    );

    try {
      await FirebaseFirestore.instance.collection('users').add({
        'full_name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': '$_selectedCountryCode ${_phoneController.text.trim()}',
        'currency': _selectedCurrency,
        'created_at': FieldValue.serverTimestamp(),
      });

      if (mounted) Navigator.pop(context);

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => SurveyScreen(
              userName: _nameController.text.trim(),
              currency: _selectedCurrency,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) Navigator.pop(context);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving data: $e")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1A237E), Color(0xFF00C853)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 25.0),
            child: Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.95),
                borderRadius: BorderRadius.circular(30),
                boxShadow: const [
                  BoxShadow(color: Colors.black26, blurRadius: 15)
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Dhana Sarathi",
                        style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1A237E),
                            letterSpacing: 1.5)),
                    const SizedBox(height: 5),
                    const Text("Your Global Wealth Charioteer",
                        style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 30),

                    // FULL NAME
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                          labelText: "Full Name",
                          prefixIcon: Icon(Icons.person_outline)),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Full name is required';
                        if (value.trim().length < 2)
                          return 'Enter a valid name';
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),

                    // EMAIL
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                          labelText: "Email ID",
                          prefixIcon: Icon(Icons.alternate_email)),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty)
                          return 'Email is required';
                        final emailRegex =
                            RegExp(r'^[\w.-]+@[\w.-]+\.\w{2,}$');
                        if (!emailRegex.hasMatch(value.trim()))
                          return 'Enter a valid email address';
                        return null;
                      },
                    ),
                    const SizedBox(height: 15),

                    // PHONE with country code
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButton<String>(
                          value: _selectedCountryCode,
                          onChanged: (val) =>
                              setState(() => _selectedCountryCode = val!),
                          items: _countryCodes
                              .map((e) => DropdownMenuItem(
                                  value: e, child: Text(e)))
                              .toList(),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextFormField(
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                                labelText: "Phone Number"),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty)
                                return 'Phone number is required';
                              final digitsOnly = RegExp(r'^[0-9]+$');
                              if (!digitsOnly.hasMatch(value.trim()))
                                return 'Enter numbers only';
                              final expectedLength =
                                  _countryPhoneLength[_selectedCountryCode];
                              if (expectedLength != null &&
                                  value.trim().length != expectedLength) {
                                return value.trim().length > expectedLength
                                    ? 'Too long — $_selectedCountryCode needs $expectedLength digits'
                                    : 'Too short — $_selectedCountryCode needs $expectedLength digits';
                              }
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 15),

                    // CURRENCY
                    DropdownButtonFormField<String>(
                      value: _selectedCurrency,
                      decoration: const InputDecoration(
                          labelText: "Base Currency",
                          prefixIcon: Icon(Icons.payments_outlined)),
                      onChanged: (val) =>
                          setState(() => _selectedCurrency = val!),
                      items: _currencies
                          .map((e) =>
                              DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                    ),

                    const SizedBox(height: 35),

                    // SUBMIT BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 55,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00C853),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15)),
                        ),
                        onPressed: () {
                          if (_formKey.currentState!.validate()) {
                            _saveUserToFirebase();
                          }
                        },
                        child: const Text("CONTINUE TO SURVEY",
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}