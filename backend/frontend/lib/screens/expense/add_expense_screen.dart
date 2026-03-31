import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:intl/intl.dart';

// ─────────────────────────────────────────────
//  ADD EXPENSE SCREEN
// ─────────────────────────────────────────────

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({super.key});

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen>
    with TickerProviderStateMixin {
  // ── Controllers ──────────────────────────────
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  final _merchantController = TextEditingController();

  // ── State ─────────────────────────────────────
  String? _selectedCategory;
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = false;
  bool _isCategorizingAI = false;
  String _paymentMethod = 'UPI';

  // ── Animation ─────────────────────────────────
  late AnimationController _slideController;
  late AnimationController _pulseController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _pulseAnimation;

  // ── Categories ────────────────────────────────
  final List<Map<String, dynamic>> _categories = [
    {'name': 'Food & Dining',   'icon': '🍽️',  'color': Color(0xFFFF6B6B)},
    {'name': 'Transport',       'icon': '🚗',  'color': Color(0xFF4ECDC4)},
    {'name': 'Shopping',        'icon': '🛍️',  'color': Color(0xFFFFE66D)},
    {'name': 'Entertainment',   'icon': '🎬',  'color': Color(0xFFA78BFA)},
    {'name': 'Health',          'icon': '💊',  'color': Color(0xFF6EE7B7)},
    {'name': 'Utilities',       'icon': '💡',  'color': Color(0xFFFBBF24)},
    {'name': 'Groceries',       'icon': '🛒',  'color': Color(0xFF34D399)},
    {'name': 'Education',       'icon': '📚',  'color': Color(0xFF60A5FA)},
    {'name': 'Travel',          'icon': '✈️',  'color': Color(0xFFF472B6)},
    {'name': 'Subscriptions',   'icon': '📱',  'color': Color(0xFF818CF8)},
    {'name': 'Personal Care',   'icon': '💆',  'color': Color(0xFFFCA5A5)},
    {'name': 'Other',           'icon': '📦',  'color': Color(0xFF9CA3AF)},
  ];

  final List<String> _paymentMethods = ['UPI', 'Cash', 'Card', 'Net Banking', 'Wallet'];

  // ── Gemini key — pull from your .env/config ───
  static const _geminiKey = String.fromEnvironment('GEMINI_API_KEY',
      defaultValue: 'YOUR_GEMINI_API_KEY');

  @override
  void initState() {
    super.initState();
    _slideController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideController, curve: Curves.easeOut));

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _slideController.forward();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _pulseController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _merchantController.dispose();
    super.dispose();
  }

  // ── AI Categorization ─────────────────────────
  Future<void> _categorizeWithAI() async {
    final note     = _noteController.text.trim();
    final merchant = _merchantController.text.trim();

    if (note.isEmpty && merchant.isEmpty) {
      _showSnack('Add a merchant or note for AI to categorize.');
      return;
    }

    setState(() => _isCategorizingAI = true);

    try {
      final model   = GenerativeModel(model: 'gemini-1.5-flash', apiKey: _geminiKey);
      final prompt  =
          'Given this expense — merchant: "$merchant", note: "$note" — '
          'classify it into exactly one of these categories: '
          '${_categories.map((c) => c['name']).join(', ')}. '
          'Reply with ONLY the category name, nothing else.';

      final response = await model.generateContent([Content.text(prompt)]);
      final aiResult = response.text?.trim() ?? '';

      final matched = _categories.firstWhere(
        (c) => c['name'].toString().toLowerCase() == aiResult.toLowerCase(),
        orElse: () => _categories.last,
      );

      setState(() => _selectedCategory = matched['name']);
      _showSnack('AI picked: ${matched['icon']} ${matched['name']}');
    } catch (e) {
      _showSnack('AI categorization failed. Pick manually.');
    } finally {
      setState(() => _isCategorizingAI = false);
    }
  }

  // ── Save Expense ──────────────────────────────
  Future<void> _saveExpense() async {
    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) { _showSnack('Enter an amount'); return; }
    if (_selectedCategory == null) { _showSnack('Pick a category'); return; }

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) { _showSnack('Enter a valid amount'); return; }

    setState(() => _isLoading = true);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) { _showSnack('Not logged in'); return; }

      final categoryData = _categories.firstWhere(
        (c) => c['name'] == _selectedCategory,
        orElse: () => _categories.last,
      );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('expenses')
          .add({
        'amount':          amount,
        'category':        _selectedCategory,
        'categoryIcon':    categoryData['icon'],
        'merchant':        _merchantController.text.trim(),
        'note':            _noteController.text.trim(),
        'paymentMethod':   _paymentMethod,
        'date':            Timestamp.fromDate(_selectedDate),
        'createdAt':       FieldValue.serverTimestamp(),
        'source':          'manual',
      });

      if (mounted) {
        _showSnack('Expense saved! 🎉');
        await Future.delayed(const Duration(milliseconds: 600));
        Navigator.pop(context, true);
      }
    } catch (e) {
      _showSnack('Error saving: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ── Date Picker ───────────────────────────────
  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.dark(
            primary:   Color(0xFF6EE7B7),
            onPrimary: Color(0xFF0F1923),
            surface:   Color(0xFF1A2535),
            onSurface: Colors.white,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF1A2535),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1923),
      body: SafeArea(
        child: SlideTransition(
          position: _slideAnimation,
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 8),
                      _buildAmountCard(),
                      const SizedBox(height: 20),
                      _buildMerchantField(),
                      const SizedBox(height: 16),
                      _buildNoteField(),
                      const SizedBox(height: 20),
                      _buildAIButton(),
                      const SizedBox(height: 24),
                      _buildSectionLabel('Category'),
                      const SizedBox(height: 12),
                      _buildCategoryGrid(),
                      const SizedBox(height: 24),
                      _buildSectionLabel('Payment Method'),
                      const SizedBox(height: 12),
                      _buildPaymentMethods(),
                      const SizedBox(height: 24),
                      _buildDateRow(),
                      const SizedBox(height: 32),
                      _buildSaveButton(),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F1923),
        border: Border(
          bottom: BorderSide(color: Colors.white.withOpacity(0.06), width: 1),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.07),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            'Add Expense',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFF6EE7B7).withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF6EE7B7).withOpacity(0.3),
              ),
            ),
            child: const Text(
              'Manual',
              style: TextStyle(
                color: Color(0xFF6EE7B7),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Amount Card ───────────────────────────────
  Widget _buildAmountCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A2535), Color(0xFF162030)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6EE7B7).withOpacity(0.06),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Amount',
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 13,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                '₹',
                style: TextStyle(
                  color: const Color(0xFF6EE7B7).withOpacity(0.8),
                  fontSize: 32,
                  fontWeight: FontWeight.w300,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
                  ],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 38,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                  decoration: InputDecoration(
                    hintText: '0.00',
                    hintStyle: TextStyle(
                      color: Colors.white.withOpacity(0.2),
                      fontSize: 38,
                      fontWeight: FontWeight.w700,
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ],
          ),
          if (_amountController.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _amountInWords(double.tryParse(_amountController.text) ?? 0),
              style: TextStyle(
                color: Colors.white.withOpacity(0.35),
                fontSize: 12,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _amountInWords(double amount) {
    if (amount == 0) return '';
    final formatted = NumberFormat('#,##,##0.00', 'en_IN').format(amount);
    return '₹$formatted';
  }

  // ── Input Fields ──────────────────────────────
  Widget _buildMerchantField() {
    return _inputField(
      controller: _merchantController,
      label: 'Merchant / Paid To',
      hint: 'e.g. Swiggy, Amazon, Uber',
      icon: Icons.storefront_outlined,
    );
  }

  Widget _buildNoteField() {
    return _inputField(
      controller: _noteController,
      label: 'Note (optional)',
      hint: 'e.g. Lunch with team',
      icon: Icons.edit_note_rounded,
      maxLines: 2,
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: TextStyle(
              color: Colors.white.withOpacity(0.5),
              fontSize: 12,
              fontWeight: FontWeight.w500,
              letterSpacing: 0.4,
            )),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFF1A2535),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.07)),
          ),
          child: TextField(
            controller: controller,
            maxLines: maxLines,
            style: const TextStyle(color: Colors.white, fontSize: 15),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.white.withOpacity(0.25), fontSize: 15),
              prefixIcon: Icon(icon, color: Colors.white.withOpacity(0.3), size: 20),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
          ),
        ),
      ],
    );
  }

  // ── AI Button ─────────────────────────────────
  Widget _buildAIButton() {
    return GestureDetector(
      onTap: _isCategorizingAI ? null : _categorizeWithAI,
      child: AnimatedBuilder(
        animation: _pulseAnimation,
        builder: (ctx, child) => Transform.scale(
          scale: _isCategorizingAI ? _pulseAnimation.value : 1.0,
          child: child,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: _isCategorizingAI
                  ? [const Color(0xFF6EE7B7).withOpacity(0.4), const Color(0xFF34D399).withOpacity(0.4)]
                  : [const Color(0xFF6EE7B7).withOpacity(0.15), const Color(0xFF34D399).withOpacity(0.08)],
            ),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: const Color(0xFF6EE7B7).withOpacity(0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_isCategorizingAI)
                const SizedBox(
                  width: 16, height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Color(0xFF6EE7B7),
                  ),
                )
              else
                const Text('✨', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Text(
                _isCategorizingAI ? 'AI is thinking...' : 'Auto-categorize with Gemini AI',
                style: const TextStyle(
                  color: Color(0xFF6EE7B7),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Category Grid ─────────────────────────────
  Widget _buildCategoryGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.1,
      ),
      itemCount: _categories.length,
      itemBuilder: (ctx, i) {
        final cat      = _categories[i];
        final isSelected = _selectedCategory == cat['name'];
        final color    = cat['color'] as Color;

        return GestureDetector(
          onTap: () => setState(() => _selectedCategory = cat['name']),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              color: isSelected ? color.withOpacity(0.2) : const Color(0xFF1A2535),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isSelected ? color.withOpacity(0.7) : Colors.white.withOpacity(0.06),
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(cat['icon'], style: const TextStyle(fontSize: 24)),
                const SizedBox(height: 6),
                Text(
                  cat['name'],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    color: isSelected ? color : Colors.white.withOpacity(0.6),
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── Payment Methods ───────────────────────────
  Widget _buildPaymentMethods() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: _paymentMethods.map((method) {
          final isSelected = _paymentMethod == method;
          return GestureDetector(
            onTap: () => setState(() => _paymentMethod = method),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF6EE7B7).withOpacity(0.15)
                    : const Color(0xFF1A2535),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF6EE7B7).withOpacity(0.5)
                      : Colors.white.withOpacity(0.07),
                ),
              ),
              child: Text(
                method,
                style: TextStyle(
                  color: isSelected ? const Color(0xFF6EE7B7) : Colors.white.withOpacity(0.55),
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ── Date Row ──────────────────────────────────
  Widget _buildDateRow() {
    return GestureDetector(
      onTap: _pickDate,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFF1A2535),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
        ),
        child: Row(
          children: [
            Icon(Icons.calendar_today_rounded,
                color: const Color(0xFF6EE7B7).withOpacity(0.7), size: 18),
            const SizedBox(width: 12),
            Text(
              DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const Spacer(),
            Icon(Icons.chevron_right_rounded,
                color: Colors.white.withOpacity(0.3), size: 20),
          ],
        ),
      ),
    );
  }

  // ── Save Button ───────────────────────────────
  Widget _buildSaveButton() {
    return GestureDetector(
      onTap: _isLoading ? null : _saveExpense,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: _isLoading
                ? [const Color(0xFF4A5568), const Color(0xFF2D3748)]
                : [const Color(0xFF6EE7B7), const Color(0xFF34D399)],
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: _isLoading
              ? []
              : [
                  BoxShadow(
                    color: const Color(0xFF6EE7B7).withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
        ),
        child: Center(
          child: _isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                )
              : const Text(
                  'Save Expense',
                  style: TextStyle(
                    color: Color(0xFF0F1923),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.3,
                  ),
                ),
        ),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────
  Widget _buildSectionLabel(String label) {
    return Text(
      label,
      style: TextStyle(
        color: Colors.white.withOpacity(0.45),
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 1.0,
      ),
    );
  }
}