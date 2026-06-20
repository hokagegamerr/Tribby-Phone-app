import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../data/data_manager.dart';
import '../models/goal.dart';
import '../theme.dart';

class BudgetScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final VoidCallback onChanged;

  const BudgetScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.onChanged,
  });

  @override
  State<BudgetScreen> createState() => BudgetScreenState();
}

class BudgetScreenState extends State<BudgetScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

  void _editOverallBudget() {
    final c = widget.colors;
    final ctrl = TextEditingController(text: widget.data.budget.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Monthly Budget',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: GoogleFonts.dmSans(color: c.text),
          decoration: const InputDecoration(labelText: 'Amount (₱)'),
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim());
              if (v != null && v > 0) {
                widget.data.budget = v;
                Navigator.pop(ctx);
                widget.onChanged();
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editCategoryBudget(String category) {
    final c = widget.colors;
    final existing = widget.data.categoryBudgets[category] ?? 0.0;
    final ctrl = TextEditingController(text: existing > 0 ? existing.toStringAsFixed(0) : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Budget for "$category"',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Set a monthly spending limit for this category.',
              style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(
              labelText: 'Monthly limit (₱)',
              hintText: 'Leave blank to remove limit',
            ),
            autofocus: true,
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          if (existing > 0)
            TextButton(
              onPressed: () {
                widget.data.setCategoryBudget(category, 0);
                Navigator.pop(ctx);
                widget.onChanged();
              },
              child: Text('Remove limit', style: TextStyle(color: c.danger)),
            ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim()) ?? 0;
              widget.data.setCategoryBudget(category, v);
              Navigator.pop(ctx);
              widget.onChanged();
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _editCategorySpent(String category) {
    final c = widget.colors;
    final currentSpent = widget.data.categoryManualSpent[category] ?? 0.0;
    final ctrl = TextEditingController(text: currentSpent > 0 ? currentSpent.toStringAsFixed(2) : '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Adjust spent for "$category"',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Add manual adjustments to the spent amount. Use positive values to add extra spending, or negative to correct overestimates.',
              style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 16),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(
              labelText: 'Adjustment amount (₱)',
              hintText: 'e.g. 100 or -50',
            ),
            autofocus: true,
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              widget.data.setCategoryManualSpent(category, 0);
              Navigator.pop(ctx);
              widget.onChanged();
            },
            child: Text('Reset to 0', style: TextStyle(color: c.danger)),
          ),
          ElevatedButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim()) ?? 0.0;
              widget.data.setCategoryManualSpent(category, v);
              Navigator.pop(ctx);
              widget.onChanged();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _addCustomCategory() {
    final c = widget.colors;
    final nameCtrl = TextEditingController();
    String selectedEmoji = '📦';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20, right: 20, top: 16,
              bottom: 24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36, height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'Add Custom Expense Category',
                  style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w800, color: c.text),
                ),
                const SizedBox(height: 8),
                Text(
                  'Create a new spending category with a name and an icon.',
                  style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameCtrl,
                  style: GoogleFonts.dmSans(color: c.text),
                  decoration: const InputDecoration(
                    labelText: 'Category name',
                    hintText: 'e.g. Coffee, Gym, Subscriptions',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text('Choose an icon:',
                        style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _EmojiPicker(
                        onEmojiSelected: (emoji) => setState(() => selectedEmoji = emoji),
                        selectedEmoji: selectedEmoji,
                        colors: c,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Please enter a name.')),
                        );
                        return;
                      }
                      if (widget.data.expenseCategories().contains(name)) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(content: Text('Category already exists or is hidden.')),
                        );
                        return;
                      }
                      widget.data.addCustomExpenseCategory(name, selectedEmoji);
                      widget.onChanged();
                      Navigator.pop(ctx);
                    },
                    child: Text('Add Category',
                        style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          );
        },
      ),
    );
  }

  void _confirmDeleteCategory(String category) {
    final c = widget.colors;
    final isDefault = defaultExpenseCategories.contains(category);
    final message = isDefault
        ? 'This is a preset category. It will be hidden from the list, but you can re-add it later.'
        : 'Remove "$category"?\n\nThis will not delete any transactions, but the category will no longer appear in the list.';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${isDefault ? 'Hide' : 'Delete'} category?'),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              if (isDefault) {
                widget.data.hideExpenseCategory(category);
              } else {
                widget.data.removeCustomExpenseCategory(category);
              }
              Navigator.pop(ctx);
              widget.onChanged();
            },
            child: Text(isDefault ? 'Hide' : 'Delete', style: TextStyle(color: c.danger)),
          ),
        ],
      ),
    );
  }

  void openAddGoal() {
    final c = widget.colors;
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    String selectedEmoji = '🎯';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20, right: 20, top: 16,
              bottom: 24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(
                  child: Container(
                    width: 36, height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: c.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Text(
                  'New Savings Goal',
                  style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w800, color: c.text),
                ),
                const SizedBox(height: 8),
                Text(
                  'What are you saving for? Pick an icon too!',
                  style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: nameCtrl,
                  style: GoogleFonts.dmSans(color: c.text),
                  decoration: const InputDecoration(
                    labelText: 'Goal name',
                    hintText: 'e.g. Emergency Fund, Vacation',
                  ),
                  autofocus: true,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: targetCtrl,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: GoogleFonts.dmSans(color: c.text),
                  decoration: const InputDecoration(
                    labelText: 'Target amount (₱)',
                    hintText: 'How much do you need?',
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Text('Goal icon:',
                        style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _EmojiPicker(
                        onEmojiSelected: (emoji) => setState(() => selectedEmoji = emoji),
                        selectedEmoji: selectedEmoji,
                        colors: c,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () async {
                      final name = nameCtrl.text.trim();
                      final target = double.tryParse(targetCtrl.text.trim()) ?? 0;
                      if (name.isEmpty || target <= 0) return;
                      await widget.data.addGoal(name, target, emoji: selectedEmoji);
                      if (ctx.mounted) Navigator.pop(ctx);
                      widget.onChanged();
                    },
                    child: Text('Create Goal',
                        style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _editGoalProgress(GoalModel goal) {
    final c = widget.colors;
    final ctrl = TextEditingController(text: goal.current.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Edit "${goal.name}"',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('Set the current saved amount. You can increase or decrease it.',
              style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(labelText: 'Current amount (₱)'),
            autofocus: true,
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final v = double.tryParse(ctrl.text.trim()) ?? 0;
              if (v >= 0) {
                await widget.data.setGoalProgress(goal, v);
                if (ctx.mounted) Navigator.pop(ctx);
                widget.onChanged();
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Amount cannot be negative.')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _openAddProgress(GoalModel goal) {
    final c = widget.colors;
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Add to "${goal.name}"',
            style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('How much did you save? Use negative to subtract.',
              style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 12),
          TextField(
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(labelText: 'Amount (₱)'),
            autofocus: true,
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final v = double.tryParse(ctrl.text.trim()) ?? 0;
              await widget.data.updateGoalProgress(goal, v);
              if (ctx.mounted) Navigator.pop(ctx);
              widget.onChanged();
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteGoal(GoalModel goal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete goal?'),
        content: Text('Remove "${goal.name}"? This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await widget.data.deleteGoal(goal);
              if (ctx.mounted) Navigator.pop(ctx);
              widget.onChanged();
            },
            child: Text('Delete', style: TextStyle(color: widget.colors.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.colors;

    return ListenableBuilder(
      listenable: widget.data,
      builder: (context, _) {
        final budget = widget.data.budget;
        final expenses = widget.data.totalExpenses();
        final budgetFrac = budget > 0 ? (expenses / budget).clamp(0.0, 1.0) : 0.0;
        final catSpend = widget.data.spendingByCategoryThisMonth();
        final allCats = widget.data.expenseCategories(); // ← expense only
        final goals = widget.data.goals.values.toList();
        final customCats = widget.data.customExpenseCategories;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            // ── Overall budget card ─────────────────────────────────────
            _card(c: c, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(Icons.tune_rounded, size: 16, color: c.cyan),
                const SizedBox(width: 8),
                Expanded(child: Text('Monthly Budget',
                    style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: c.text))),
                InkWell(
                  onTap: _editOverallBudget,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: c.cyan.withOpacity(0.1), borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('Edit', style: GoogleFonts.dmSans(color: c.cyan, fontWeight: FontWeight.w700, fontSize: 12)),
                  ),
                ),
              ]),
              const SizedBox(height: 16),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(_currency.format(expenses),
                    style: GoogleFonts.dmSans(fontSize: 22, fontWeight: FontWeight.w800, color: c.text)),
                Text('of ${_currency.format(budget)}',
                    style: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted)),
              ]),
              const SizedBox(height: 10),
              _progressBar(c, budgetFrac),
              const SizedBox(height: 8),
              Text(
                budgetFrac >= 1.0
                    ? 'Budget exceeded — consider reviewing your spending'
                    : budgetFrac >= 0.8
                        ? '${(budgetFrac * 100).toStringAsFixed(0)}% used — running low'
                        : '${_currency.format(budget - expenses)} remaining this month',
                style: GoogleFonts.dmSans(
                  fontSize: 12,
                  color: budgetFrac >= 1.0 ? c.danger : budgetFrac >= 0.8 ? c.warning : c.textMuted,
                ),
              ),
            ])),
            const SizedBox(height: 8),

            // ── Category budgets ────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: _sectionLabel(c, Icons.category_rounded, 'Category Budgets',
                      sub: 'Tap to set limit or adjust spent'),
                ),
                InkWell(
                  onTap: _addCustomCategory,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: c.cyan.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 14, color: c.cyan),
                        const SizedBox(width: 4),
                        Text('Add',
                            style: GoogleFonts.dmSans(color: c.cyan, fontWeight: FontWeight.w700, fontSize: 12)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            Container(
              decoration: BoxDecoration(
                color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border),
              ),
              child: Column(
                children: allCats.asMap().entries.map((entry) {
                  final i = entry.key;
                  final cat = entry.value;
                  final spent = catSpend[cat] ?? 0;
                  final limit = widget.data.categoryBudgets[cat] ?? 0.0;
                  final frac = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
                  final dot = categoryColor(cat, allCats);
                  final isCustom = customCats.any((e) => e['name'] == cat);
                  final emoji = widget.data.getCategoryEmoji(cat);

                  return Column(children: [
                    if (i > 0) Divider(height: 1, color: c.border),
                    InkWell(
                      onTap: () => _editCategoryBudget(cat),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Row(children: [
                            Container(
                              width: 28, height: 28,
                              decoration: BoxDecoration(
                                color: dot.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Text(emoji, style: const TextStyle(fontSize: 16)),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(cat,
                                style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, fontSize: 14, color: c.text))),
                            InkWell(
                              onTap: () => _confirmDeleteCategory(cat),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: c.danger.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: c.danger.withOpacity(0.3)),
                                ),
                                child: Icon(Icons.delete_outline_rounded,
                                    size: 14, color: c.danger),
                              ),
                            ),
                            const SizedBox(width: 4),
                            InkWell(
                              onTap: () => _editCategorySpent(cat),
                              borderRadius: BorderRadius.circular(6),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                                decoration: BoxDecoration(
                                  color: c.cardLight,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: c.border),
                                ),
                                child: Text('Spent',
                                    style: GoogleFonts.dmSans(fontSize: 10, color: c.textMuted)),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              limit > 0
                                  ? '${_currency.format(spent)} / ${_currency.format(limit)}'
                                  : spent > 0 ? _currency.format(spent) : 'No limit',
                              style: GoogleFonts.dmSans(
                                fontSize: 12,
                                color: limit > 0 && spent > limit ? c.danger : c.textMuted,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, size: 16, color: c.textMuted),
                          ]),
                          if (limit > 0) ...[
                            const SizedBox(height: 10),
                            _progressBar(c, frac, compact: true),
                          ],
                        ]),
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            ),
            const SizedBox(height: 20),

            // ── Savings goals ───────────────────────────────────────────
            _sectionLabel(c, Icons.savings_rounded, 'Savings Goals',
                sub: goals.isEmpty ? 'Tap the + button to create your first goal' : null),
            if (goals.isEmpty)
              Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border),
                ),
                child: Column(children: [
                  Icon(Icons.savings_outlined, size: 48, color: c.border),
                  const SizedBox(height: 12),
                  Text('No savings goals yet',
                      style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
                  const SizedBox(height: 6),
                  Text('Create a goal to track progress toward something you\'re saving for — like a vacation, emergency fund, or gadget.',
                      style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted, height: 1.5),
                      textAlign: TextAlign.center),
                ]),
              )
            else
              ...goals.map((g) => _GoalCard(
                goal: g, c: c, currency: _currency,
                onAdd: () => _openAddProgress(g),
                onEdit: () => _editGoalProgress(g),
                onDelete: () => _confirmDeleteGoal(g),
              )),
          ],
        );
      },
    );
  }

  Widget _sectionLabel(AppColors c, IconData icon, String title, {String? sub}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Icon(icon, size: 16, color: c.cyan),
        const SizedBox(width: 8),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
          if (sub != null) Text(sub, style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted)),
        ]),
      ]),
    );
  }

  Widget _progressBar(AppColors c, double fraction, {bool compact = false}) {
    Color color;
    if (fraction >= 1.0) color = c.danger;
    else if (fraction >= 0.8) color = c.warning;
    else color = c.success;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: fraction,
        backgroundColor: c.border,
        valueColor: AlwaysStoppedAnimation<Color>(color),
        minHeight: compact ? 5 : 9,
      ),
    );
  }

  Widget _card({required AppColors c, required Widget child, EdgeInsets? margin}) {
    return Container(
      margin: margin ?? const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

// ── Goal card ─────────────────────────────────────────────────────────────────

class _GoalCard extends StatelessWidget {
  final GoalModel goal;
  final AppColors c;
  final NumberFormat currency;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _GoalCard({
    required this.goal, required this.c, required this.currency,
    required this.onAdd, required this.onEdit, required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final progress = goal.progress;
    final barColor = goal.isComplete ? c.success : c.cyan;
    final emoji = goal.emoji ?? '🎯';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: goal.isComplete ? c.success.withOpacity(0.4) : c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 8),
          if (goal.isComplete) ...[
            Icon(Icons.check_circle_rounded, size: 18, color: c.success),
            const SizedBox(width: 6),
          ],
          Expanded(child: Text(goal.name,
              style: GoogleFonts.dmSans(
                fontWeight: FontWeight.w700, fontSize: 15,
                color: goal.isComplete ? c.success : c.text,
              ))),
          InkWell(
            onTap: onEdit,
            borderRadius: BorderRadius.circular(6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: c.cardLight,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: c.border),
              ),
              child: Text('Edit',
                  style: GoogleFonts.dmSans(fontSize: 10, color: c.textMuted)),
            ),
          ),
          const SizedBox(width: 4),
          if (!goal.isComplete)
            InkWell(
              onTap: onAdd,
              borderRadius: BorderRadius.circular(8),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: c.cyan.withOpacity(0.10), borderRadius: BorderRadius.circular(8)),
                child: Text('+ Add', style: GoogleFonts.dmSans(color: c.cyan, fontWeight: FontWeight.w700, fontSize: 12)),
              ),
            ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onDelete,
            borderRadius: BorderRadius.circular(8),
            child: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
          ),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: progress, backgroundColor: c.border,
            valueColor: AlwaysStoppedAnimation<Color>(barColor), minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(currency.format(goal.current),
              style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w700, color: c.text)),
          Text('${(progress * 100).toStringAsFixed(0)}% of ${currency.format(goal.target)}',
              style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted)),
        ]),
      ]),
    );
  }
}

// ── Emoji picker widget ──────────────────────────────────────────────────────

class _EmojiPicker extends StatefulWidget {
  final Function(String) onEmojiSelected;
  final String selectedEmoji;
  final AppColors colors;

  const _EmojiPicker({
    required this.onEmojiSelected,
    required this.selectedEmoji,
    required this.colors,
  });

  @override
  State<_EmojiPicker> createState() => _EmojiPickerState();
}

class _EmojiPickerState extends State<_EmojiPicker> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _filter = '';

  final List<String> _commonEmojis = [
    '🎯', '💰', '🏠', '🚗', '✈️', '🎓', '💊', '🍔', '☕', '🛒',
    '📱', '💻', '🎮', '🎬', '🎵', '📚', '🏥', '💪', '❤️', '⭐',
    '🔥', '🌈', '🎉', '🏆', '🎁', '💎', '🔮', '🦄', '🌟', '⚡',
    '🏦', '📈', '💳', '📊', '🧾', '📆', '⏰', '🔔', '📌', '📝'
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final allEmojis = _commonEmojis;
    final filtered = _filter.isEmpty
        ? allEmojis
        : allEmojis.where((e) => e.contains(_filter)).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.cardLight,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: c.cyan),
              ),
              child: Center(
                child: Text(
                  widget.selectedEmoji,
                  style: const TextStyle(fontSize: 24),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _searchCtrl,
                style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
                decoration: InputDecoration(
                  hintText: 'Search emoji or paste one',
                  hintStyle: GoogleFonts.dmSans(color: c.textMuted, fontSize: 12),
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: c.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: c.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: c.cyan, width: 2),
                  ),
                ),
                onChanged: (v) => setState(() => _filter = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 100,
          decoration: BoxDecoration(
            color: c.cardLight,
            borderRadius: BorderRadius.circular(10),
          ),
          child: GridView.builder(
            padding: const EdgeInsets.all(6),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
              childAspectRatio: 1.0,
            ),
            itemCount: filtered.length,
            itemBuilder: (ctx, index) {
              final emoji = filtered[index];
              final isSelected = emoji == widget.selectedEmoji;
              return GestureDetector(
                onTap: () => widget.onEmojiSelected(emoji),
                child: Container(
                  decoration: BoxDecoration(
                    color: isSelected ? c.cyan.withOpacity(0.2) : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    border: isSelected ? Border.all(color: c.cyan, width: 2) : null,
                  ),
                  child: Center(
                    child: Text(emoji, style: const TextStyle(fontSize: 18)),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Type above to filter, or paste any emoji.',
          style: GoogleFonts.dmSans(fontSize: 10, color: widget.colors.textMuted),
        ),
      ],
    );
  }
}