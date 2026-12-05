import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const BaonBuddyApp());
}

// ---------------------------------------------------------------------------
// THEME
// ---------------------------------------------------------------------------
const Color kTeal = Color(0xFF0F766E);
const Color kAmber = Color(0xFFF59E0B);

class BaonBuddyApp extends StatelessWidget {
  const BaonBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BaonBuddy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: kTeal, secondary: kAmber),
        useMaterial3: true,
      ),
      // Dark mode follows the phone's system setting.
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: kTeal, brightness: Brightness.dark),
        useMaterial3: true,
      ),
      themeMode: ThemeMode.system,
      home: const SplashScreen(),
    );
  }
}

// ---------------------------------------------------------------------------
// HELPERS & CONSTANTS
// ---------------------------------------------------------------------------
class ExpenseCategory {
  final String name;
  final IconData icon;
  final Color color;
  const ExpenseCategory(this.name, this.icon, this.color);
}

const List<ExpenseCategory> kCategories = [
  ExpenseCategory('Food', Icons.restaurant, Color(0xFFEA580C)),
  ExpenseCategory('Fare', Icons.directions_bus, Color(0xFF2563EB)),
  ExpenseCategory('School', Icons.menu_book, Color(0xFF7C3AED)),
  ExpenseCategory('Other', Icons.category, Color(0xFF64748B)),
];

ExpenseCategory categoryOf(String name) => kCategories.firstWhere(
      (c) => c.name == name,
  orElse: () => kCategories.last,
);

/// Formats a number as pesos with thousands separators, e.g. ₱1,250.50
String peso(double value) {
  final parts = value.abs().toStringAsFixed(2).split('.');
  final whole = parts[0].replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',');
  return '${value < 0 ? '-' : ''}₱$whole.${parts[1]}';
}

String formatDate(DateTime d) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  return '${months[d.month - 1]} ${d.day}, ${d.year}';
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

// ---------------------------------------------------------------------------
// DATA MODEL
// ---------------------------------------------------------------------------
class Expense {
  final String id;
  final String title;
  final double amount;
  final String category;
  final DateTime date;

  const Expense({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'amount': amount,
    'category': category,
    'date': date.toIso8601String(),
  };

  factory Expense.fromJson(Map<String, dynamic> json) => Expense(
    id: json['id'] as String,
    title: json['title'] as String,
    amount: (json['amount'] as num).toDouble(),
    category: json['category'] as String,
    // Falls back to today if the saved date is in an old/unknown format.
    date: DateTime.tryParse(json['date']?.toString() ?? '') ??
        DateTime.now(),
  );
}

// ---------------------------------------------------------------------------
// 1. SPLASH SCREEN
// ---------------------------------------------------------------------------
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kTeal,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.account_balance_wallet_rounded,
                    size: 88, color: Colors.white),
                const SizedBox(height: 20),
                const Text('BaonBuddy',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 10),
                const Text(
                  'Smart daily allowance & expense tracker for college students.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: 40),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: kAmber,
                    foregroundColor: Colors.black87,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 36, vertical: 14),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const MainShell()),
                    );
                  },
                  child: const Text('Start Tracking',
                      style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// MAIN SHELL (holds all app state + bottom navigation)
// ---------------------------------------------------------------------------
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  bool _loading = true;
  double _allowance = 1500.0;
  List<Expense> _expenses = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    double allowance = 1500.0;
    List<Expense> expenses = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      allowance = prefs.getDouble('allowance') ?? 1500.0;
      final raw = prefs.getString('expenses');
      if (raw != null) {
        final List decoded = jsonDecode(raw);
        expenses = decoded
            .map((e) => Expense.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      }
    } catch (_) {
      // If saved data is corrupted, start fresh instead of crashing.
    }
    if (!mounted) return;
    setState(() {
      _allowance = allowance;
      _expenses = expenses;
      _loading = false;
    });
  }

  Future<void> _saveData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('allowance', _allowance);
    await prefs.setString(
        'expenses', jsonEncode(_expenses.map((e) => e.toJson()).toList()));
  }

  void _saveExpense(Expense expense, bool isEdit) {
    setState(() {
      if (isEdit) {
        final idx = _expenses.indexWhere((e) => e.id == expense.id);
        if (idx != -1) _expenses[idx] = expense;
      } else {
        _expenses.insert(0, expense);
      }
    });
    _saveData();
  }

  /// Deletes an expense and offers an UNDO in the SnackBar.
  void _deleteExpense(Expense expense) {
    final index = _expenses.indexWhere((e) => e.id == expense.id);
    if (index == -1) return;
    setState(() => _expenses.removeAt(index));
    _saveData();

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('"${expense.title}" deleted'),
          action: SnackBarAction(
            label: 'UNDO',
            onPressed: () {
              setState(() =>
                  _expenses.insert(index.clamp(0, _expenses.length), expense));
              _saveData();
            },
          ),
        ),
      );
  }

  void _updateAllowance(double value) {
    setState(() => _allowance = value);
    _saveData();
  }

  void _resetExpenses() {
    setState(() => _expenses = []);
    _saveData();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All expenses cleared')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      // IndexedStack keeps each tab's state (e.g. the search text) alive.
      body: IndexedStack(
        index: _currentIndex,
        children: [
          HomeScreen(
            allowance: _allowance,
            expenses: _expenses,
            onSaveExpense: _saveExpense,
            onDeleteExpense: _deleteExpense,
          ),
          SummaryScreen(
            allowance: _allowance,
            expenses: _expenses,
            onUpdateAllowance: _updateAllowance,
            onReset: _resetExpenses,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Expenses'),
          NavigationDestination(
              icon: Icon(Icons.pie_chart_outline),
              selectedIcon: Icon(Icons.pie_chart),
              label: 'Summary'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. HOME SCREEN (READ, SEARCH, FILTER, SWIPE-TO-DELETE, TAP-TO-EDIT)
// ---------------------------------------------------------------------------
class HomeScreen extends StatefulWidget {
  final double allowance;
  final List<Expense> expenses;
  final void Function(Expense expense, bool isEdit) onSaveExpense;
  final void Function(Expense expense) onDeleteExpense;

  const HomeScreen({
    super.key,
    required this.allowance,
    required this.expenses,
    required this.onSaveExpense,
    required this.onDeleteExpense,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'All';
  String _searchQuery = '';
  final TextEditingController _searchCtrl = TextEditingController();
  final List<String> _filters = ['All', ...kCategories.map((c) => c.name)];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _openForm({Expense? existing}) async {
    final result = await Navigator.push<Expense>(
      context,
      MaterialPageRoute(builder: (_) => ExpenseFormScreen(existing: existing)),
    );
    if (result == null || !mounted) return;
    widget.onSaveExpense(result, existing != null);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
            content: Text(existing == null
                ? 'Expense added!'
                : 'Expense updated!')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final now = DateTime.now();

    final totalSpent =
    widget.expenses.fold(0.0, (sum, item) => sum + item.amount);
    final spentToday = widget.expenses
        .where((e) => isSameDay(e.date, now))
        .fold(0.0, (sum, item) => sum + item.amount);
    final remaining = widget.allowance - totalSpent;
    final usedRatio = widget.allowance > 0
        ? (totalSpent / widget.allowance).clamp(0.0, 1.0)
        : 0.0;
    final isOver = remaining < 0;
    final isLow = !isOver && widget.allowance > 0 && usedRatio >= 0.8;

    // Filter + search, newest date first.
    final filtered = widget.expenses.where((e) {
      final matchesCat =
          _selectedCategory == 'All' || e.category == _selectedCategory;
      final matchesSearch =
      e.title.toLowerCase().contains(_searchQuery.toLowerCase().trim());
      return matchesCat && matchesSearch;
    }).toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    final hasFilter = _selectedCategory != 'All' || _searchQuery.isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('BaonBuddy',
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            // ----- Balance card -----
            Card(
              color: kTeal,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Remaining Baon',
                                style: TextStyle(color: Colors.white70)),
                            Text(
                              peso(remaining),
                              style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: isOver
                                      ? const Color(0xFFFCA5A5)
                                      : Colors.white),
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Total Spent',
                                style: TextStyle(color: Colors.white70)),
                            Text(
                              peso(totalSpent),
                              style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFFDE68A)),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    LinearProgressIndicator(
                      value: usedRatio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(6),
                      backgroundColor: Colors.white24,
                      color: isOver
                          ? const Color(0xFFFCA5A5)
                          : (isLow ? kAmber : Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Spent today: ${peso(spentToday)}',
                            style: const TextStyle(
                                color: Colors.white70, fontSize: 13)),
                        if (isOver)
                          const Text('Over budget!',
                              style: TextStyle(
                                  color: Color(0xFFFCA5A5),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13))
                        else if (isLow)
                          const Text('Almost out of baon',
                              style: TextStyle(
                                  color: kAmber,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // ----- Search bar -----
            TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search expenses...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchQuery.isEmpty
                    ? null
                    : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = '');
                  },
                ),
                border:
                OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (val) => setState(() => _searchQuery = val),
            ),
            const SizedBox(height: 8),

            // ----- Category chips -----
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final cat = _filters[idx];
                  return ChoiceChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // ----- Expense list -----
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          hasFilter
                              ? Icons.search_off
                              : Icons.receipt_long_outlined,
                          size: 56,
                          color: scheme.outline),
                      const SizedBox(height: 12),
                      Text(
                        hasFilter
                            ? 'No expenses match your search or filter.'
                            : 'No expenses recorded yet.\nTap "Add Expense" to start!',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: scheme.outline),
                      ),
                    ],
                  ),
                ),
              )
                  : ListView.builder(
                padding: const EdgeInsets.only(bottom: 88),
                itemCount: filtered.length,
                itemBuilder: (_, idx) {
                  final item = filtered[idx];
                  final cat = categoryOf(item.category);
                  return Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.only(right: 24),
                      alignment: Alignment.centerRight,
                      decoration: BoxDecoration(
                        color: scheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.delete,
                          color: scheme.onErrorContainer),
                    ),
                    onDismissed: (_) => widget.onDeleteExpense(item),
                    child: Card(
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _openForm(existing: item),
                        leading: CircleAvatar(
                          backgroundColor: cat.color,
                          child: Icon(cat.icon,
                              color: Colors.white, size: 20),
                        ),
                        title: Text(item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600)),
                        subtitle: Text(
                            '${item.category} • ${formatDate(item.date)}'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(peso(item.amount),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15)),
                            IconButton(
                              tooltip: 'Delete',
                              icon: Icon(Icons.delete_outline,
                                  size: 20, color: scheme.error),
                              onPressed: () =>
                                  widget.onDeleteExpense(item),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. ADD / EDIT EXPENSE SCREEN (CREATE & UPDATE WITH VALIDATION)
// ---------------------------------------------------------------------------
class ExpenseFormScreen extends StatefulWidget {
  final Expense? existing;
  const ExpenseFormScreen({super.key, this.existing});

  @override
  State<ExpenseFormScreen> createState() => _ExpenseFormScreenState();
}

class _ExpenseFormScreenState extends State<ExpenseFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleCtrl;
  late final TextEditingController _amountCtrl;
  late String _category;
  late DateTime _date;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _amountCtrl = TextEditingController(
        text: e == null
            ? ''
            : (e.amount == e.amount.roundToDouble()
            ? e.amount.toStringAsFixed(0)
            : e.amount.toStringAsFixed(2)));
    _category = e?.category ?? kCategories.first.name;
    _date = e?.date ?? DateTime.now();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final expense = Expense(
      id: widget.existing?.id ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleCtrl.text.trim(),
      amount: double.parse(_amountCtrl.text.replaceAll(',', '').trim()),
      category: _category,
      date: _date,
    );
    Navigator.pop(context, expense);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Expense' : 'Add Expense')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleCtrl,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Expense Title (e.g., Lunch, Jeepney Fare)',
                  prefixIcon: Icon(Icons.edit_note),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isEmpty) return 'Please enter a title';
                  if (text.length > 40) return 'Title is too long (max 40)';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountCtrl,
                keyboardType:
                const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (₱)',
                  prefixIcon: Icon(Icons.payments_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (val) {
                  final parsed =
                  double.tryParse((val ?? '').replaceAll(',', '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter a valid amount greater than 0';
                  }
                  if (parsed > 1000000) return 'Amount is too large';
                  return null;
                },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  prefixIcon: Icon(Icons.label_outline),
                  border: OutlineInputBorder(),
                ),
                items: kCategories
                    .map((c) => DropdownMenuItem(
                  value: c.name,
                  child: Row(children: [
                    Icon(c.icon, size: 18, color: c.color),
                    const SizedBox(width: 10),
                    Text(c.name),
                  ]),
                ))
                    .toList(),
                onChanged: (val) => setState(() => _category = val!),
              ),
              const SizedBox(height: 16),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(4),
                child: InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Date',
                    prefixIcon: Icon(Icons.calendar_today_outlined),
                    border: OutlineInputBorder(),
                  ),
                  child: Text(formatDate(_date)),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _submit,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(isEdit ? 'Update Expense' : 'Save Expense'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. SUMMARY & BUDGET SCREEN
// ---------------------------------------------------------------------------
class SummaryScreen extends StatelessWidget {
  final double allowance;
  final List<Expense> expenses;
  final void Function(double) onUpdateAllowance;
  final VoidCallback onReset;

  const SummaryScreen({
    super.key,
    required this.allowance,
    required this.expenses,
    required this.onUpdateAllowance,
    required this.onReset,
  });

  void _showAllowanceDialog(BuildContext context) {
    final ctrl = TextEditingController(
        text: allowance == allowance.roundToDouble()
            ? allowance.toStringAsFixed(0)
            : allowance.toStringAsFixed(2));
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Set Allowance (₱)'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              prefixText: '₱ ',
              border: OutlineInputBorder(),
            ),
            validator: (val) {
              final parsed =
              double.tryParse((val ?? '').replaceAll(',', '').trim());
              if (parsed == null || parsed <= 0) {
                return 'Enter an amount greater than 0';
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              onUpdateAllowance(
                  double.parse(ctrl.text.replaceAll(',', '').trim()));
              Navigator.pop(dialogContext);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Allowance updated!')),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear all expenses?'),
        content: const Text(
            'This removes every recorded expense. Your allowance stays the same. This cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error),
            onPressed: () {
              Navigator.pop(dialogContext);
              onReset();
            },
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final totalSpent = expenses.fold(0.0, (sum, e) => sum + e.amount);
    final remaining = allowance - totalSpent;

    return Scaffold(
      appBar: AppBar(title: const Text('Spending Summary')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ----- Budget card -----
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Current Allowance Budget'),
                            const SizedBox(height: 4),
                            Text(peso(allowance),
                                style: const TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _showAllowanceDialog(context),
                        icon: const Icon(Icons.edit, size: 18),
                        label: const Text('Edit'),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _MiniStat(label: 'Spent', value: peso(totalSpent)),
                      _MiniStat(
                        label: 'Remaining',
                        value: peso(remaining),
                        color: remaining < 0 ? scheme.error : kTeal,
                      ),
                      _MiniStat(
                          label: 'Expenses', value: '${expenses.length}'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text('Breakdown by Category',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ...kCategories.map((cat) {
            final catTotal = expenses
                .where((e) => e.category == cat.name)
                .fold(0.0, (sum, e) => sum + e.amount);
            final ratio = totalSpent > 0 ? (catTotal / totalSpent) : 0.0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(cat.icon, size: 18, color: cat.color),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(cat.name,
                            style:
                            const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                      Text(
                          '${peso(catTotal)}  (${(ratio * 100).toStringAsFixed(0)}%)'),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    color: cat.color,
                    borderRadius: BorderRadius.circular(6),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: scheme.error,
              side: BorderSide(color: scheme.error),
            ),
            onPressed: expenses.isEmpty ? null : () => _confirmReset(context),
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('Clear All Expenses'),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _MiniStat({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: TextStyle(
                fontSize: 12, color: Theme.of(context).colorScheme.outline)),
        const SizedBox(height: 2),
        Text(value,
            style: TextStyle(
                fontSize: 15, fontWeight: FontWeight.bold, color: color)),
      ],
    );
  }
}
