import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../budget/budget_screen.dart';
import '../expense/add_expense_screen.dart';
import '../expense/expense_history_screen.dart';

class DashboardScreen extends StatefulWidget {
  final String userName;
  final String currency;
  final Map<String, dynamic> surveyGoals;

  const DashboardScreen({
    super.key,
    required this.userName,
    required this.currency,
    required this.surveyGoals,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // ── REAL-TIME DATA ───────────────────────────
  double _totalBalance = 0.0;
  double _monthlyIncome = 0.0;
  double _monthlyExpense = 0.0;
  Map<String, dynamic> _surveyGoals = {};
  bool _isLoading = true;

  // ── STREAM SUBSCRIPTIONS ─────────────────────
  Stream<QuerySnapshot>? _transactionStream;
  Stream<QuerySnapshot>? _surveyStream;

  String get _symbol {
    if (widget.currency.contains('₹')) return '₹';
    if (widget.currency.contains('\$')) return '\$';
    if (widget.currency.contains('£')) return '£';
    if (widget.currency.contains('€')) return '€';
    if (widget.currency.contains('¥')) return '¥';
    return widget.currency.split(' ').first;
  }

  @override
  void initState() {
    super.initState();
    _initStreams();
  }

  // ── INIT REAL-TIME STREAMS ───────────────────
  void _initStreams() {
    // Real-time transaction stream
    _transactionStream = FirebaseFirestore.instance
        .collection('transactions')
        .where('user_name', isEqualTo: widget.userName)
        .snapshots();

    // Real-time survey stream
    _surveyStream = FirebaseFirestore.instance
        .collection('surveys')
        .where('user_name', isEqualTo: widget.userName)
        .limit(1)
        .snapshots();

    // Listen to transactions
    _transactionStream!.listen((snapshot) {
      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);

      double totalExpenses = 0.0;
      double monthlyExpenses = 0.0;

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final amount = (data['amount'] ?? 0.0).toDouble();
        final createdAt = (data['created_at'] as Timestamp?)?.toDate();

        totalExpenses += amount;
        if (createdAt != null && createdAt.isAfter(startOfMonth)) {
          monthlyExpenses += amount;
        }
      }

      if (mounted) {
        setState(() {
          _monthlyExpense = monthlyExpenses;
          _totalBalance = _monthlyIncome - totalExpenses;
        });
      }
    });

    // Listen to survey goals
    _surveyStream!.listen((snapshot) {
      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data() as Map<String, dynamic>;

        // Extract income
        final rawAmount = data['target_amount']?.toString() ?? '0';
        final numericOnly = rawAmount.replaceAll(RegExp(r'[^0-9.]'), '');
        final income = double.tryParse(numericOnly) ?? 0.0;

        if (mounted) {
          setState(() {
            _monthlyIncome = income;
            _surveyGoals = {
              'savings_goal': data['primary_goal'] ?? 'Not set',
              'investment_type': data['investment_type'] ?? 'Not set',
              'financial_goal': data['primary_goal'] ?? 'Not set',
              'monthly_budget': data['target_amount'] ?? 'Not set',
            };
            _isLoading = false;
          });
        }
      } else {
        // No survey data yet
        if (mounted) {
          setState(() {
            _surveyGoals = widget.surveyGoals; // fallback to passed-in goals
            _isLoading = false;
          });
        }
      }
    });
  }

  // ── NAVIGATE TO ADD EXPENSE ──────────────────
  void _goToAddExpense() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AddExpenseScreen()),
    );
    // No need to reload — stream auto-updates!
  }

  // ── NAVIGATE TO EXPENSE HISTORY ──────────────
  void _goToExpenseHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExpenseHistoryScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Use Firestore goals if loaded, else fallback to passed-in goals
    final goals = _surveyGoals.isNotEmpty ? _surveyGoals : widget.surveyGoals;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: _isLoading
            ? const Center(
                child: CircularProgressIndicator(color: Color(0xFF00C853)))
            : RefreshIndicator(
                color: const Color(0xFF00C853),
                onRefresh: () async => _initStreams(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      // ── TOP BAR ─────────────────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Welcome back,",
                                  style: TextStyle(
                                      color: Colors.grey[600], fontSize: 14)),
                              Text(widget.userName,
                                  style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF1A237E))),
                            ],
                          ),
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: const Color(0xFF1A237E),
                            child: Text(
                              widget.userName.isNotEmpty
                                  ? widget.userName[0].toUpperCase()
                                  : "U",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 25),

                      // ── BALANCE CARD ─────────────────────
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(25),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF1A237E), Color(0xFF00C853)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(25),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF1A237E).withOpacity(0.3),
                              blurRadius: 20,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("Total Balance",
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 14)),
                            const SizedBox(height: 8),
                            Text(
                              "$_symbol${_totalBalance.toStringAsFixed(2)}",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _balanceStat(
                                    Icons.arrow_downward_rounded,
                                    "Income",
                                    "$_symbol${_monthlyIncome.toStringAsFixed(0)}",
                                    Colors.greenAccent),
                                _balanceStat(
                                    Icons.arrow_upward_rounded,
                                    "Expenses",
                                    "$_symbol${_monthlyExpense.toStringAsFixed(0)}",
                                    Colors.redAccent),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 25),

                      // ── SURVEY GOALS ─────────────────────
                      const Text("Your Financial Goals",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A237E))),
                      const SizedBox(height: 12),

                      _goalCard(
                        icon: Icons.savings_outlined,
                        title: "Savings Goal",
                        value: goals['savings_goal'] ?? "Not set",
                        color: const Color(0xFF00C853),
                      ),
                      const SizedBox(height: 10),
                      _goalCard(
                        icon: Icons.trending_up_rounded,
                        title: "Investment Interest",
                        value: goals['investment_type'] ?? "Not set",
                        color: const Color(0xFF1A237E),
                      ),
                      const SizedBox(height: 10),
                      _goalCard(
                        icon: Icons.flag_outlined,
                        title: "Financial Goal",
                        value: goals['financial_goal'] ?? "Not set",
                        color: const Color(0xFFFF6F00),
                      ),
                      const SizedBox(height: 10),
                      _goalCard(
                        icon: Icons.account_balance_wallet_outlined,
                        title: "Monthly Budget",
                        value: goals['monthly_budget'] ?? "Not set",
                        color: const Color(0xFF6A1B9A),
                      ),
                      const SizedBox(height: 25),

                      // ── QUICK ACTIONS ────────────────────
                      const Text("Quick Actions",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A237E))),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _quickAction(
                            Icons.add_card_outlined,
                            "Add\nExpense",
                            const Color(0xFF00C853),
                            onTap: _goToAddExpense,
                          ),
                          _quickAction(
                            Icons.bar_chart_rounded,
                            "Reports",
                            const Color(0xFF1A237E),
                            onTap: _goToExpenseHistory,
                          ),
                          _quickAction(
                            Icons.account_balance_outlined,
                            "Budget",
                            const Color(0xFFFF6F00),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => BudgetScreen(
                                  userName: widget.userName,
                                  currency: widget.currency,
                                ),
                              ),
                            ),
                          ),
                          _quickAction(
                            Icons.tips_and_updates_outlined,
                            "AI Tips",
                            const Color(0xFF6A1B9A),
                          ),
                        ],
                      ),
                      const SizedBox(height: 90),
                    ],
                  ),
                ),
              ),
      ),

      // ── FLOATING ACTION BUTTON ───────────────
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showModalBottomSheet(
            context: context,
            backgroundColor: Colors.transparent,
            builder: (context) => _aiTrackerSheet(),
          );
        },
        backgroundColor: const Color(0xFF00C853),
        elevation: 8,
        icon: const Icon(Icons.auto_awesome, color: Colors.white),
        label: const Text(
          "AI Tracker",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  // ── HELPER WIDGETS ───────────────────────────

  Widget _balanceStat(
      IconData icon, String label, String amount, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(amount,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
    );
  }

  Widget _goalCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                Text(value,
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF1A237E))),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: Colors.grey[400]),
        ],
      ),
    );
  }

  Widget _quickAction(IconData icon, String label, Color color,
      {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, color: color, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey[700])),
        ],
      ),
    );
  }

  Widget _aiTrackerSheet() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Icon(Icons.auto_awesome, color: Color(0xFF00C853), size: 40),
          const SizedBox(height: 10),
          const Text("AI Expense Tracker",
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A237E))),
          const SizedBox(height: 8),
          Text("How would you like to add an expense?",
              style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 25),

          // Manual Entry
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A237E),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: () {
                Navigator.pop(context);
                _goToAddExpense();
              },
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
              label: const Text("Manual Entry",
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 10),

          // AI Tracking
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00C853),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15)),
              ),
              onPressed: () {
                Navigator.pop(context);
                // TODO: Navigate to AI Voice Tracker screen
              },
              icon: const Icon(Icons.mic_rounded, color: Colors.white),
              label: const Text("Start AI Tracking",
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}