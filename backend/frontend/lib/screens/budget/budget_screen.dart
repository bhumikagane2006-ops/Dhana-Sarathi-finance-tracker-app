import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetScreen extends StatefulWidget {
  final String userName;
  final String currency;

  const BudgetScreen({
    super.key,
    required this.userName,
    required this.currency,
  });

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen> {
  String get _symbol {
    if (widget.currency.contains('₹')) return '₹';
    if (widget.currency.contains('\$')) return '\$';
    if (widget.currency.contains('£')) return '£';
    if (widget.currency.contains('€')) return '€';
    if (widget.currency.contains('¥')) return '¥';
    return widget.currency.split(' ').first;
  }

  final List<Map<String, dynamic>> _categories = [
    {'name': 'Food', 'icon': Icons.restaurant_outlined, 'color': const Color(0xFFFF6F00), 'budget': 5000.0, 'spent': 0.0, 'isCustom': false},
    {'name': 'Transport', 'icon': Icons.directions_car_outlined, 'color': const Color(0xFF1A237E), 'budget': 3000.0, 'spent': 0.0, 'isCustom': false},
    {'name': 'Shopping', 'icon': Icons.shopping_bag_outlined, 'color': const Color(0xFF6A1B9A), 'budget': 4000.0, 'spent': 0.0, 'isCustom': false},
    {'name': 'Bills', 'icon': Icons.receipt_long_outlined, 'color': const Color(0xFF00C853), 'budget': 6000.0, 'spent': 0.0, 'isCustom': false},
    {'name': 'Healthcare', 'icon': Icons.local_hospital_outlined, 'color': const Color(0xFFE53935), 'budget': 2000.0, 'spent': 0.0, 'isCustom': false},
  ];

  // Available icons for custom categories
  final List<Map<String, dynamic>> _availableIcons = [
    {'icon': Icons.movie_outlined, 'label': 'Entertainment'},
    {'icon': Icons.school_outlined, 'label': 'Education'},
    {'icon': Icons.fitness_center_outlined, 'label': 'Fitness'},
    {'icon': Icons.travel_explore_outlined, 'label': 'Travel'},
    {'icon': Icons.pets_outlined, 'label': 'Pets'},
    {'icon': Icons.coffee_outlined, 'label': 'Cafe'},
    {'icon': Icons.home_outlined, 'label': 'Home'},
    {'icon': Icons.celebration_outlined, 'label': 'Events'},
  ];

  // Available colors for custom categories
  final List<Color> _availableColors = [
    const Color(0xFFFF6F00),
    const Color(0xFF1A237E),
    const Color(0xFF6A1B9A),
    const Color(0xFF00C853),
    const Color(0xFFE53935),
    const Color(0xFF0288D1),
    const Color(0xFF558B2F),
    const Color(0xFFAD1457),
  ];

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadBudgetData();
  }

  // ── LOAD FROM FIREBASE ──────────────────────────────────
  Future<void> _loadBudgetData() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('budgets')
          .where('user_name', isEqualTo: widget.userName)
          .get();

      if (snapshot.docs.isNotEmpty) {
        final data = snapshot.docs.first.data();

        // Load basic category data
        setState(() {
          for (var cat in _categories) {
            final name = cat['name'].toString().toLowerCase();
            cat['budget'] = (data['${name}_budget'] ?? cat['budget']).toDouble();
            cat['spent'] = (data['${name}_spent'] ?? 0.0).toDouble();
          }
        });

        // Load custom categories
        final customSnapshot = await FirebaseFirestore.instance
            .collection('custom_categories')
            .where('user_name', isEqualTo: widget.userName)
            .get();

        for (var doc in customSnapshot.docs) {
          final d = doc.data();
          setState(() {
            _categories.add({
              'name': d['name'],
              'icon': _iconFromString(d['icon']),
              'color': Color(d['color']),
              'budget': (d['budget'] ?? 0.0).toDouble(),
              'spent': (d['spent'] ?? 0.0).toDouble(),
              'isCustom': true,
              'docId': doc.id,
            });
          });
        }
      }
    } catch (e) {
      debugPrint("Error loading budget: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ── SAVE TO FIREBASE ────────────────────────────────────
  Future<void> _saveBudgetData() async {
    try {
      final Map<String, dynamic> data = {
        'user_name': widget.userName,
        'updated_at': FieldValue.serverTimestamp(),
      };
      for (var cat in _categories.where((c) => c['isCustom'] == false)) {
        final name = cat['name'].toString().toLowerCase();
        data['${name}_budget'] = cat['budget'];
        data['${name}_spent'] = cat['spent'];
      }

      final snapshot = await FirebaseFirestore.instance
          .collection('budgets')
          .where('user_name', isEqualTo: widget.userName)
          .get();

      if (snapshot.docs.isNotEmpty) {
        await snapshot.docs.first.reference.update(data);
      } else {
        await FirebaseFirestore.instance.collection('budgets').add(data);
      }
    } catch (e) {
      debugPrint("Error saving budget: $e");
    }
  }

  // ── SAVE CUSTOM CATEGORY ────────────────────────────────
  Future<void> _saveCustomCategory(Map<String, dynamic> cat) async {
    try {
      if (cat.containsKey('docId')) {
        await FirebaseFirestore.instance
            .collection('custom_categories')
            .doc(cat['docId'])
            .update({
          'budget': cat['budget'],
          'spent': cat['spent'],
          'updated_at': FieldValue.serverTimestamp(),
        });
      } else {
        final doc = await FirebaseFirestore.instance
            .collection('custom_categories')
            .add({
          'user_name': widget.userName,
          'name': cat['name'],
          'icon': _iconToString(cat['icon']),
          'color': (cat['color'] as Color).value,
          'budget': cat['budget'],
          'spent': cat['spent'],
          'created_at': FieldValue.serverTimestamp(),
        });
        cat['docId'] = doc.id;
      }
    } catch (e) {
      debugPrint("Error saving custom category: $e");
    }
  }

  // ── DELETE CUSTOM CATEGORY ──────────────────────────────
  Future<void> _deleteCustomCategory(int index) async {
    final cat = _categories[index];
    try {
      if (cat.containsKey('docId')) {
        await FirebaseFirestore.instance
            .collection('custom_categories')
            .doc(cat['docId'])
            .delete();
      }
      setState(() => _categories.removeAt(index));
    } catch (e) {
      debugPrint("Error deleting category: $e");
    }
  }

  // ── ADD CUSTOM CATEGORY DIALOG ──────────────────────────
  void _showAddCustomCategoryDialog() {
    final nameController = TextEditingController();
    final budgetController = TextEditingController();
    IconData selectedIcon = _availableIcons[0]['icon'];
    Color selectedColor = _availableColors[0];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Add Custom Category",
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1A237E))),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Category Name
                TextField(
                  controller: nameController,
                  decoration: InputDecoration(
                    labelText: "Category Name",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),

                // Budget Amount
                TextField(
                  controller: budgetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    prefixText: "$_symbol ",
                    labelText: "Monthly Budget",
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),

                // Icon Picker
                const Text("Choose Icon", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: _availableIcons.map((item) {
                    final isSelected = selectedIcon == item['icon'];
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedIcon = item['icon']),
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF1A237E).withOpacity(0.1) : Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF1A237E) : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Icon(item['icon'], color: isSelected ? const Color(0xFF1A237E) : Colors.grey, size: 22),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                // Color Picker
                const Text("Choose Color", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  children: _availableColors.map((color) {
                    final isSelected = selectedColor == color;
                    return GestureDetector(
                      onTap: () => setDialogState(() => selectedColor = color),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isSelected ? Colors.black : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A237E)),
              onPressed: () async {
                if (nameController.text.trim().isEmpty) return;
                final budget = double.tryParse(budgetController.text.trim()) ?? 0.0;
                final newCat = {
                  'name': nameController.text.trim(),
                  'icon': selectedIcon,
                  'color': selectedColor,
                  'budget': budget,
                  'spent': 0.0,
                  'isCustom': true,
                };
                setState(() => _categories.add(newCat));
                await _saveCustomCategory(newCat);
                Navigator.pop(context);
              },
              child: const Text("Add", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  // ── EDIT BUDGET DIALOG ──────────────────────────────────
  void _showEditBudgetDialog(int index) {
    final budgetController = TextEditingController(
        text: _categories[index]['budget'].toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(_categories[index]['icon'], color: _categories[index]['color']),
            const SizedBox(width: 10),
            Text("Set ${_categories[index]['name']} Budget"),
          ],
        ),
        content: TextField(
          controller: budgetController,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            prefixText: "$_symbol ",
            prefixStyle: const TextStyle(fontWeight: FontWeight.bold),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            labelText: "Monthly Limit",
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A237E)),
            onPressed: () async {
              final val = double.tryParse(budgetController.text.trim());
              if (val != null && val > 0) {
                setState(() => _categories[index]['budget'] = val);
                _categories[index]['isCustom'] == true
                    ? await _saveCustomCategory(_categories[index])
                    : await _saveBudgetData();
                Navigator.pop(context);
              }
            },
            child: const Text("Save", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── ADD EXPENSE DIALOG ──────────────────────────────────
  void _showAddExpenseDialog(int index) {
    final expenseController = TextEditingController();
    final noteController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(_categories[index]['icon'], color: _categories[index]['color']),
            const SizedBox(width: 10),
            Text("Add ${_categories[index]['name']} Expense"),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: expenseController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                prefixText: "$_symbol ",
                prefixStyle: const TextStyle(fontWeight: FontWeight.bold),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                labelText: "Amount",
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteController,
              decoration: InputDecoration(
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                labelText: "Note (optional)",
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF00C853)),
            onPressed: () async {
              final val = double.tryParse(expenseController.text.trim());
              if (val != null && val > 0) {
                setState(() => _categories[index]['spent'] += val);
                _categories[index]['isCustom'] == true
                    ? await _saveCustomCategory(_categories[index])
                    : await _saveBudgetData();

                await FirebaseFirestore.instance.collection('transactions').add({
                  'user_name': widget.userName,
                  'category': _categories[index]['name'],
                  'amount': val,
                  'note': noteController.text.trim(),
                  'created_at': FieldValue.serverTimestamp(),
                });

                Navigator.pop(context);
                _checkAlerts(index);
              }
            },
            child: const Text("Add", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── ALERT CHECK ─────────────────────────────────────────
  void _checkAlerts(int index) {
    final spent = _categories[index]['spent'] as double;
    final budget = _categories[index]['budget'] as double;
    final percent = (spent / budget) * 100;
    final name = _categories[index]['name'];

    if (percent >= 100) {
      _showAlert("🚨 Over Budget!", "You have exceeded your $name budget!", Colors.red);
    } else if (percent >= 80) {
      _showAlert("⚠️ Almost There!", "You've used ${percent.toStringAsFixed(0)}% of your $name budget.", const Color(0xFFFF6F00));
    }
  }

  void _showAlert(String title, String message, Color color) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: color),
            onPressed: () => Navigator.pop(context),
            child: const Text("OK", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── ICON HELPERS ─────────────────────────────────────────
  String _iconToString(IconData icon) => icon.codePoint.toString();
  IconData _iconFromString(String code) {
    final point = int.tryParse(code) ?? Icons.category_outlined.codePoint;
    return IconData(point, fontFamily: 'MaterialIcons');
  }

  // ── TOTALS ───────────────────────────────────────────────
  double get _totalBudget => _categories.fold(0, (sum, c) => sum + (c['budget'] as double));
  double get _totalSpent => _categories.fold(0, (sum, c) => sum + (c['spent'] as double));
  double get _totalRemaining => _totalBudget - _totalSpent;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFF1A237E),
        title: const Text("Budget Tracker",
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF00C853)))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [

                  // ── MONTHLY SUMMARY CARD ──────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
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
                            blurRadius: 15,
                            offset: const Offset(0, 6))
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Monthly Overview",
                            style: TextStyle(color: Colors.white70, fontSize: 14)),
                        const SizedBox(height: 6),
                        Text("$_symbol${_totalBudget.toStringAsFixed(0)} total budget",
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 26,
                                fontWeight: FontWeight.bold)),
                        const SizedBox(height: 16),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: _totalBudget > 0
                                ? (_totalSpent / _totalBudget).clamp(0.0, 1.0)
                                : 0,
                            backgroundColor: Colors.white24,
                            color: _totalSpent >= _totalBudget ? Colors.red : Colors.white,
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _summaryStat("Spent", "$_symbol${_totalSpent.toStringAsFixed(0)}", Colors.redAccent),
                            _summaryStat(
                                "Remaining",
                                "$_symbol${_totalRemaining.toStringAsFixed(0)}",
                                _totalRemaining < 0 ? Colors.red : Colors.greenAccent),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),

                  // ── SECTION HEADER ────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Categories",
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1A237E))),
                      TextButton.icon(
                        onPressed: _showAddCustomCategoryDialog,
                        icon: const Icon(Icons.add_circle_outline, color: Color(0xFF00C853)),
                        label: const Text("Add Custom",
                            style: TextStyle(color: Color(0xFF00C853), fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // ── CATEGORY CARDS ────────────────────────
                  ...List.generate(_categories.length, (index) {
                    final cat = _categories[index];
                    final spent = cat['spent'] as double;
                    final budget = cat['budget'] as double;
                    final progress = budget > 0 ? (spent / budget).clamp(0.0, 1.0) : 0.0;
                    final percent = (progress * 100).toStringAsFixed(0);
                    final isOver = spent >= budget && budget > 0;
                    final isNear = spent >= budget * 0.8 && !isOver;
                    final isCustom = cat['isCustom'] as bool;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isOver
                              ? Colors.red.shade200
                              : isNear
                                  ? Colors.orange.shade200
                                  : Colors.transparent,
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: (cat['color'] as Color).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(cat['icon'] as IconData,
                                    color: cat['color'] as Color, size: 22),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Text(cat['name'] as String,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold, fontSize: 15)),
                                            if (isCustom) ...[
                                              const SizedBox(width: 6),
                                              Container(
                                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: Colors.grey.shade100,
                                                  borderRadius: BorderRadius.circular(6),
                                                ),
                                                child: const Text("Custom",
                                                    style: TextStyle(fontSize: 10, color: Colors.grey)),
                                              ),
                                            ],
                                          ],
                                        ),
                                        if (isOver)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                                color: Colors.red.shade50,
                                                borderRadius: BorderRadius.circular(8)),
                                            child: const Text("Over!",
                                                style: TextStyle(
                                                    color: Colors.red,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold)),
                                          )
                                        else if (isNear)
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                                color: Colors.orange.shade50,
                                                borderRadius: BorderRadius.circular(8)),
                                            child: Text("$percent%",
                                                style: TextStyle(
                                                    color: Colors.orange.shade700,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold)),
                                          ),
                                      ],
                                    ),
                                    Text(
                                        "$_symbol${spent.toStringAsFixed(0)} / $_symbol${budget.toStringAsFixed(0)}",
                                        style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                                  ],
                                ),
                              ),
                              // Delete button for custom categories
                              if (isCustom)
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, color: Colors.red, size: 20),
                                  onPressed: () => showDialog(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                                      title: const Text("Delete Category?"),
                                      content: Text("Are you sure you want to delete '${cat['name']}'?"),
                                      actions: [
                                        TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
                                        ElevatedButton(
                                          style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                                          onPressed: () {
                                            Navigator.pop(context);
                                            _deleteCustomCategory(index);
                                          },
                                          child: const Text("Delete", style: TextStyle(color: Colors.white)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Progress Bar
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progress,
                              backgroundColor: Colors.grey.shade200,
                              color: isOver
                                  ? Colors.red
                                  : isNear
                                      ? Colors.orange
                                      : cat['color'] as Color,
                              minHeight: 8,
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Action Buttons
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () => _showEditBudgetDialog(index),
                                  icon: const Icon(Icons.edit_outlined, size: 16),
                                  label: const Text("Set Limit"),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: cat['color'] as Color,
                                    side: BorderSide(color: cat['color'] as Color),
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: () => _showAddExpenseDialog(index),
                                  icon: const Icon(Icons.add, size: 16, color: Colors.white),
                                  label: const Text("Add Expense",
                                      style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: cat['color'] as Color,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }

  Widget _summaryStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text(value,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16)),
      ],
    );
  }
}