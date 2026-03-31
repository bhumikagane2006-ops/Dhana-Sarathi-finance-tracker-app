import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────
//  EXPENSE HISTORY SCREEN
// ─────────────────────────────────────────────

class ExpenseHistoryScreen extends StatefulWidget {
  const ExpenseHistoryScreen({super.key});

  @override
  State<ExpenseHistoryScreen> createState() => _ExpenseHistoryScreenState();
}

class _ExpenseHistoryScreenState extends State<ExpenseHistoryScreen>
    with SingleTickerProviderStateMixin {
  // ── State ─────────────────────────────────────
  List<Map<String, dynamic>> _allExpenses = [];
  List<Map<String, dynamic>> _filteredExpenses = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  String _selectedMonth = 'All';

  final TextEditingController _searchController = TextEditingController();
  late AnimationController _animController;

  // ── Filters ───────────────────────────────────
  final List<String> _filters = [
    'All', 'Food & Dining', 'Transport', 'Shopping',
    'Entertainment', 'Health', 'Utilities', 'Groceries',
    'Education', 'Travel', 'Subscriptions', 'Personal Care', 'Other'
  ];

  // ── Category styling ──────────────────────────
  final Map<String, Map<String, dynamic>> _categoryStyle = {
    'Food & Dining':  {'icon': '🍽️', 'color': Color(0xFFFF6B6B)},
    'Transport':      {'icon': '🚗', 'color': Color(0xFF4ECDC4)},
    'Shopping':       {'icon': '🛍️', 'color': Color(0xFFFFE66D)},
    'Entertainment':  {'icon': '🎬', 'color': Color(0xFFA78BFA)},
    'Health':         {'icon': '💊', 'color': Color(0xFF6EE7B7)},
    'Utilities':      {'icon': '💡', 'color': Color(0xFFFBBF24)},
    'Groceries':      {'icon': '🛒', 'color': Color(0xFF34D399)},
    'Education':      {'icon': '📚', 'color': Color(0xFF60A5FA)},
    'Travel':         {'icon': '✈️', 'color': Color(0xFFF472B6)},
    'Subscriptions':  {'icon': '📱', 'color': Color(0xFF818CF8)},
    'Personal Care':  {'icon': '💆', 'color': Color(0xFFFCA5A5)},
    'Other':          {'icon': '📦', 'color': Color(0xFF9CA3AF)},
  };

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    )..forward();
    _fetchExpenses();
  }

  @override
  void dispose() {
    _animController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // ── Fetch from Firestore ──────────────────────
  Future<void> _fetchExpenses() async {
    setState(() => _isLoading = true);
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('expenses')
          .orderBy('date', descending: true)
          .get();

      final expenses = snapshot.docs.map((doc) {
        final data = doc.data();
        return {
          'id':            doc.id,
          'amount':        (data['amount'] ?? 0.0).toDouble(),
          'category':      data['category'] ?? 'Other',
          'categoryIcon':  data['categoryIcon'] ?? '📦',
          'merchant':      data['merchant'] ?? '',
          'note':          data['note'] ?? '',
          'paymentMethod': data['paymentMethod'] ?? 'UPI',
          'date':          (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
          'source':        data['source'] ?? 'manual',
        };
      }).toList();

      setState(() {
        _allExpenses = expenses;
        _filteredExpenses = expenses;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error fetching expenses: $e');
      setState(() => _isLoading = false);
    }
  }

  // ── Filter & Search ───────────────────────────
  void _applyFilters() {
    setState(() {
      _filteredExpenses = _allExpenses.where((e) {
        final matchCategory = _selectedFilter == 'All' ||
            e['category'] == _selectedFilter;
        final matchSearch = _searchQuery.isEmpty ||
            e['merchant'].toString().toLowerCase().contains(_searchQuery) ||
            e['note'].toString().toLowerCase().contains(_searchQuery) ||
            e['category'].toString().toLowerCase().contains(_searchQuery);
        final matchMonth = _selectedMonth == 'All' ||
            DateFormat('MMM yyyy').format(e['date']) == _selectedMonth;
        return matchCategory && matchSearch && matchMonth;
      }).toList();
    });
  }

  // ── Delete expense ────────────────────────────
  Future<void> _deleteExpense(String id) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('expenses')
        .doc(id)
        .delete();

    setState(() {
      _allExpenses.removeWhere((e) => e['id'] == id);
    });
    _applyFilters();
    _showSnack('Expense deleted');
  }

  // ── Total of filtered list ────────────────────
  double get _filteredTotal =>
      _filteredExpenses.fold(0.0, (sum, e) => sum + (e['amount'] as double));

  // ── Unique months for dropdown ────────────────
  List<String> get _monthOptions {
    final months = _allExpenses
        .map((e) => DateFormat('MMM yyyy').format(e['date'] as DateTime))
        .toSet()
        .toList();
    months.sort((a, b) {
      final da = DateFormat('MMM yyyy').parse(a);
      final db = DateFormat('MMM yyyy').parse(b);
      return db.compareTo(da);
    });
    return ['All', ...months];
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(color: Colors.white)),
      backgroundColor: const Color(0xFF1A237E),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ─────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSummaryBar(),
            _buildSearchBar(),
            _buildMonthDropdown(),
            _buildCategoryFilterChips(),
            const SizedBox(height: 8),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: Color(0xFF00C853)))
                  : _filteredExpenses.isEmpty
                      ? _buildEmptyState()
                      : _buildExpenseList(),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      color: Colors.white,
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFF1A237E), size: 18),
            ),
          ),
          const SizedBox(width: 16),
          const Text(
            'Expense History',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1A237E),
            ),
          ),
          const Spacer(),
          GestureDetector(
            onTap: _fetchExpenses,
            child: Container(
              width: 40, height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFFF4F6FA),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.refresh_rounded,
                  color: Color(0xFF1A237E), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  // ── Summary Bar ───────────────────────────────
  Widget _buildSummaryBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A237E), Color(0xFF00C853)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Showing',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(
                '${_filteredExpenses.length} transactions',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text('Total Spent',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(
                '₹${_filteredTotal.toStringAsFixed(2)}',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Search Bar ────────────────────────────────
  Widget _buildSearchBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8)
        ],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (val) {
          _searchQuery = val.toLowerCase();
          _applyFilters();
        },
        decoration: InputDecoration(
          hintText: 'Search merchant, note, category...',
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 14),
          prefixIcon: Icon(Icons.search_rounded,
              color: Colors.grey[400], size: 20),
          suffixIcon: _searchQuery.isNotEmpty
              ? GestureDetector(
                  onTap: () {
                    _searchController.clear();
                    _searchQuery = '';
                    _applyFilters();
                  },
                  child: Icon(Icons.close_rounded,
                      color: Colors.grey[400], size: 18),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  // ── Month Dropdown ────────────────────────────
  Widget _buildMonthDropdown() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      child: Row(
        children: [
          const Text('Month:',
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A237E))),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF1A237E).withOpacity(0.2)),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _selectedMonth,
                isDense: true,
                style: const TextStyle(
                    color: Color(0xFF1A237E),
                    fontWeight: FontWeight.w600,
                    fontSize: 13),
                items: _monthOptions
                    .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                    .toList(),
                onChanged: (val) {
                  setState(() => _selectedMonth = val ?? 'All');
                  _applyFilters();
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Category Filter Chips ─────────────────────
  Widget _buildCategoryFilterChips() {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
        itemCount: _filters.length,
        itemBuilder: (ctx, i) {
          final filter = _filters[i];
          final isSelected = _selectedFilter == filter;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedFilter = filter);
              _applyFilters();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF1A237E) : Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFF1A237E)
                      : Colors.grey.withOpacity(0.2),
                ),
              ),
              child: Text(
                filter,
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.grey[600],
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ── Expense List ──────────────────────────────
  Widget _buildExpenseList() {
    // Group by date
    final Map<String, List<Map<String, dynamic>>> grouped = {};
    for (final e in _filteredExpenses) {
      final dateKey = DateFormat('dd MMM yyyy').format(e['date'] as DateTime);
      grouped.putIfAbsent(dateKey, () => []).add(e);
    }
    final dateKeys = grouped.keys.toList();

    return RefreshIndicator(
      color: const Color(0xFF00C853),
      onRefresh: _fetchExpenses,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        physics: const BouncingScrollPhysics(),
        itemCount: dateKeys.length,
        itemBuilder: (ctx, i) {
          final dateKey = dateKeys[i];
          final dayExpenses = grouped[dateKey]!;
          final dayTotal = dayExpenses.fold(
              0.0, (sum, e) => sum + (e['amount'] as double));

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date header
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDateHeader(dateKey),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1A237E),
                      ),
                    ),
                    Text(
                      '₹${dayTotal.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ),
              ),
              // Expense cards for this date
              ...dayExpenses.map((e) => _buildExpenseCard(e)),
            ],
          );
        },
      ),
    );
  }

  String _formatDateHeader(String dateKey) {
    final date = DateFormat('dd MMM yyyy').parse(dateKey);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final d = DateTime(date.year, date.month, date.day);

    if (d == today) return 'Today';
    if (d == yesterday) return 'Yesterday';
    return dateKey;
  }

  // ── Expense Card ──────────────────────────────
  Widget _buildExpenseCard(Map<String, dynamic> expense) {
    final category = expense['category'] as String;
    final style = _categoryStyle[category] ?? _categoryStyle['Other']!;
    final color = style['color'] as Color;
    final icon  = style['icon'] as String;

    return Dismissible(
      key: Key(expense['id']),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: Colors.white, size: 24),
      ),
      confirmDismiss: (_) async {
        return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete Expense?'),
            content: const Text('This cannot be undone.'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Cancel')),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Delete',
                      style: TextStyle(color: Colors.red))),
            ],
          ),
        );
      },
      onDismissed: (_) => _deleteExpense(expense['id']),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.04), blurRadius: 8)
          ],
        ),
        child: Row(
          children: [
            // Category icon circle
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(icon, style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 14),
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    expense['merchant'].isNotEmpty
                        ? expense['merchant']
                        : category,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      color: Color(0xFF1A237E),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                              color: color,
                              fontSize: 10,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        expense['paymentMethod'],
                        style: TextStyle(
                            color: Colors.grey[400], fontSize: 11),
                      ),
                    ],
                  ),
                  if ((expense['note'] as String).isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      expense['note'],
                      style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 11),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            // Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₹${(expense['amount'] as double).toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    color: Color(0xFF1A237E),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  DateFormat('h:mm a').format(expense['date'] as DateTime),
                  style: TextStyle(color: Colors.grey[400], fontSize: 10),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ───────────────────────────────
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('🧾', style: TextStyle(fontSize: 52)),
          const SizedBox(height: 16),
          const Text(
            'No expenses found',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A237E)),
          ),
          const SizedBox(height: 8),
          Text(
            'Try changing the filter or add a new expense',
            style: TextStyle(color: Colors.grey[500], fontSize: 13),
          ),
        ],
      ),
    );
  }
}