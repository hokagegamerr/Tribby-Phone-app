import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/data_manager.dart';
import '../theme.dart';

/// Shown only on first launch. Three steps:
///   1. Welcome — what Tribby does
///   2. Set monthly budget
///   3. Optionally add first transaction
/// After completing or skipping, user lands on the main app.
class OnboardingScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  // Step 2 — budget
  final _budgetCtrl = TextEditingController(text: '20000');

  // Step 3 — first transaction
  final _descCtrl   = TextEditingController();
  final _amountCtrl = TextEditingController();
  bool _isIncome    = false;
  String _selectedCategory = '';

  @override
  void dispose() {
    _pageCtrl.dispose();
    _budgetCtrl.dispose();
    _descCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  void _next() {
    if (_page < 2) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }
  }

  void _goTo(int page) {
    _pageCtrl.animateToPage(
      page,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finish() async {
    // Save budget
    final budgetVal = double.tryParse(_budgetCtrl.text.trim()) ?? 20000;
    if (budgetVal > 0) widget.data.budget = budgetVal;

    // Save first transaction if filled in
    final desc   = _descCtrl.text.trim();
    final amtStr = _amountCtrl.text.trim();
    final cat    = _selectedCategory.trim();
    if (desc.isNotEmpty && amtStr.isNotEmpty && cat.isNotEmpty) {
      final amt = double.tryParse(amtStr);
      if (amt != null && amt > 0) {
        await widget.data.addTransaction(
          description: desc,
          amount: _isIncome ? amt : -amt,
          category: cat,
        );
      }
    }

    HapticFeedback.lightImpact();
    widget.onComplete();
  }

  // Helper to get the current category list based on type
  List<String> _getCategories() {
    return _isIncome
        ? widget.data.incomeCategories()
        : widget.data.expenseCategories();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress dots
            Padding(
              padding: const EdgeInsets.only(top: 20, bottom: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(3, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _page == i ? 24 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: _page == i ? c.cyan : c.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                )),
              ),
            ),

            // Pages
            Expanded(
              child: PageView(
                controller: _pageCtrl,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (p) => setState(() => _page = p),
                children: [
                  _WelcomePage(c: c, onNext: _next),
                  _BudgetPage(c: c, ctrl: _budgetCtrl, onNext: _next, onSkip: _next),
                  _FirstTransactionPage(
                    c: c,
                    descCtrl: _descCtrl,
                    amountCtrl: _amountCtrl,
                    isIncome: _isIncome,
                    selectedCategory: _selectedCategory,
                    onToggleType: (v) {
                      setState(() {
                        _isIncome = v;
                        // Auto-select the first category from the new list
                        final list = _getCategories();
                        if (list.isNotEmpty) {
                          _selectedCategory = list.first;
                        }
                      });
                    },
                    onCategorySelected: (cat) => setState(() => _selectedCategory = cat),
                    onFinish: _finish,
                    onSkip: _finish,
                    getCategories: _getCategories,
                  ),
                ],
              ),
            ),

            // Back button (pages 1+)
            if (_page > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: TextButton.icon(
                  onPressed: () => _goTo(_page - 1),
                  icon: Icon(Icons.arrow_back_rounded, size: 16, color: c.textMuted),
                  label: Text('Back', style: GoogleFonts.dmSans(color: c.textMuted, fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Page 1: Welcome ───────────────────────────────────────────────────────────

class _WelcomePage extends StatelessWidget {
  final AppColors c;
  final VoidCallback onNext;
  const _WelcomePage({required this.c, required this.onNext});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [c.cyan.withOpacity(0.3), c.purple.withOpacity(0.3)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: c.cyan.withOpacity(0.4)),
            ),
            child: Icon(Icons.account_balance_wallet_rounded, size: 48, color: c.cyan),
          ),
          const SizedBox(height: 32),
          Text(
            'Welcome to Tribby',
            style: GoogleFonts.dmSans(
              fontSize: 28, fontWeight: FontWeight.w800,
              color: c.text, letterSpacing: -0.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            'Your simple personal finance tracker.\nTrack spending, set budgets, and reach your savings goals.',
            style: GoogleFonts.dmSans(fontSize: 15, color: c.textMuted, height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),

          // Feature highlights
          ...[
            (Icons.receipt_long_rounded, 'Log income and expenses in seconds'),
            (Icons.pie_chart_rounded,    'See where your money goes'),
            (Icons.savings_rounded,      'Track savings goals'),
            (Icons.event_repeat_rounded, 'Automate recurring bills'),
          ].map((f) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(children: [
              Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: c.cyan.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(f.$1, size: 18, color: c.cyan),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(f.$2,
                    style: GoogleFonts.dmSans(fontSize: 14, color: c.text, fontWeight: FontWeight.w500)),
              ),
            ]),
          )),
          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: onNext,
              child: Text(
                'Get started',
                style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Page 2: Set budget ────────────────────────────────────────────────────────

class _BudgetPage extends StatelessWidget {
  final AppColors c;
  final TextEditingController ctrl;
  final VoidCallback onNext;
  final VoidCallback onSkip;

  const _BudgetPage({
    required this.c,
    required this.ctrl,
    required this.onNext,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        left: 32, right: 32, top: 16,
        bottom: 16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: c.warning.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.tune_rounded, size: 28, color: c.warning),
          ),
          const SizedBox(height: 24),
          Text(
            'Set your monthly budget',
            style: GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.w800, color: c.text, letterSpacing: -0.4),
          ),
          const SizedBox(height: 10),
          Text(
            'How much do you plan to spend each month? You can change this anytime.',
            style: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted, height: 1.5),
          ),
          const SizedBox(height: 32),

          // Quick presets
          Text('Quick select:', style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [5000, 10000, 15000, 20000, 30000, 50000].map((v) =>
              ActionChip(
                label: Text('₱${_fmt(v)}',
                    style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: c.text)),
                backgroundColor: c.card,
                side: BorderSide(color: c.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onPressed: () => ctrl.text = v.toString(),
              ),
            ).toList(),
          ),
          const SizedBox(height: 20),

          // Manual input
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700, color: c.text),
            decoration: InputDecoration(
              prefixText: '₱  ',
              prefixStyle: GoogleFonts.dmSans(fontSize: 24, color: c.textMuted, fontWeight: FontWeight.w500),
              hintText: '20,000',
              hintStyle: GoogleFonts.dmSans(fontSize: 28, color: c.border),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: c.cyan, width: 2)),
            ),
          ),
          const Spacer(),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: onNext,
              child: Text('Continue', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: onSkip,
              child: Text("I'll set this later",
                  style: GoogleFonts.dmSans(color: c.textMuted, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }

  String _fmt(int v) {
    if (v >= 1000) return '${v ~/ 1000}k';
    return v.toString();
  }
}

// ── Page 3: First transaction ─────────────────────────────────────────────────

class _FirstTransactionPage extends StatelessWidget {
  final AppColors c;
  final TextEditingController descCtrl;
  final TextEditingController amountCtrl;
  final bool isIncome;
  final String selectedCategory;
  final ValueChanged<bool> onToggleType;
  final ValueChanged<String> onCategorySelected;
  final VoidCallback onFinish;
  final VoidCallback onSkip;
  final List<String> Function() getCategories; // dynamic list

  const _FirstTransactionPage({
    required this.c,
    required this.descCtrl,
    required this.amountCtrl,
    required this.isIncome,
    required this.selectedCategory,
    required this.onToggleType,
    required this.onCategorySelected,
    required this.onFinish,
    required this.onSkip,
    required this.getCategories,
  });

  @override
  Widget build(BuildContext context) {
    final categories = getCategories();

    return SingleChildScrollView(
      padding: EdgeInsets.only(
        left: 32, right: 32, top: 16,
        bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(
              color: c.success.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(Icons.add_circle_rounded, size: 28, color: c.success),
          ),
          const SizedBox(height: 24),
          Text(
            'Add your first transaction',
            style: GoogleFonts.dmSans(fontSize: 24, fontWeight: FontWeight.w800, color: c.text, letterSpacing: -0.4),
          ),
          const SizedBox(height: 10),
          Text(
            "Optional — you can always do this from the Transactions tab.",
            style: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted, height: 1.5),
          ),
          const SizedBox(height: 28),

          // Type toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.cardLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Row(children: [
              Expanded(child: _TypeButton(label: 'Expense', selected: !isIncome, color: c.danger, onTap: () => onToggleType(false))),
              Expanded(child: _TypeButton(label: 'Income',  selected: isIncome,  color: c.success, onTap: () => onToggleType(true))),
            ]),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.dmSans(fontSize: 28, fontWeight: FontWeight.w700,
                color: isIncome ? c.success : c.danger),
            decoration: InputDecoration(
              prefixText: '₱  ',
              prefixStyle: GoogleFonts.dmSans(fontSize: 22, color: c.textMuted),
              hintText: '0.00',
              hintStyle: GoogleFonts.dmSans(fontSize: 28, color: c.border),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: UnderlineInputBorder(
                  borderSide: BorderSide(color: isIncome ? c.success : c.danger, width: 2)),
            ),
          ),
          const SizedBox(height: 20),

          TextField(
            controller: descCtrl,
            style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
            decoration: InputDecoration(
              labelText: 'What was this for?',
              hintText: 'e.g. Groceries, Salary…',
              labelStyle: GoogleFonts.dmSans(color: c.textMuted),
            ),
          ),
          const SizedBox(height: 14),

          // ⭐ Dynamic category chips (old style, clickable buttons)
          Text('Category:', style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: categories.map((cat) {
              final selected = selectedCategory == cat;
              return ChoiceChip(
                label: Text(cat,
                    style: GoogleFonts.dmSans(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.black : c.text,
                    )),
                selected: selected,
                selectedColor: c.cyan,
                backgroundColor: c.card,
                side: BorderSide(color: selected ? c.cyan : c.border),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                onSelected: (_) => onCategorySelected(cat),
              );
            }).toList(),
          ),
          const SizedBox(height: 32),

          SizedBox(
            width: double.infinity,
            height: 54,
            child: ElevatedButton(
              onPressed: onFinish,
              child: Text('All done — open Tribby',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: TextButton(
              onPressed: onSkip,
              child: Text("Skip for now",
                  style: GoogleFonts.dmSans(color: c.textMuted, fontSize: 13)),
            ),
          ),
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;
  const _TypeButton({required this.label, required this.selected, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: color.withOpacity(0.4)) : null,
        ),
        child: Center(
          child: Text(label,
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700, fontSize: 14,
                color: selected ? color : Colors.grey,
              )),
        ),
      ),
    );
  }
}