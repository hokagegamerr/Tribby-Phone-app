import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../data/data_manager.dart';
import '../services/notification_service.dart';
import '../theme.dart';

/// Centralized settings — appearance, budget defaults, category management,
/// notification defaults, and data controls. Pulling all of this out of the
/// Budget screen and app bar keeps those screens focused on one job each.
class SettingsScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final VoidCallback onChanged;

  const SettingsScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.isDark,
    required this.onToggleTheme,
    required this.onChanged,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

  // null = haven't checked yet this screen visit
  bool? _notifGranted;

  Future<void> _checkNotifPermission() async {
    final granted = await NotificationService().requestPermission();
    if (mounted) setState(() => _notifGranted = granted);
  }

  void _editBudget() {
    final c = widget.colors;
    final ctrl = TextEditingController(text: widget.data.budget.toStringAsFixed(0));
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Monthly Budget', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.cyan)),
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
                setState(() {});
              } else {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Enter an amount greater than 0.')),
                );
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _pickDefaultReminder() {
    final c = widget.colors;
    showModalBottomSheet(
      context: context,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) {
        const options = [0, 1, 2, 3, 7, 14];
        const labels = ['On the day', '1 day before', '2 days before', '3 days before', '1 week before', '2 weeks before'];
        return SafeArea(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const SizedBox(height: 12),
            Container(width: 36, height: 4, decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Default reminder for new bills', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 16, color: c.text)),
              ),
            ),
            const SizedBox(height: 8),
            ...List.generate(options.length, (i) => ListTile(
              title: Text(labels[i], style: GoogleFonts.dmSans(color: c.text)),
              trailing: widget.data.defaultNotifyDaysBefore == options[i] ? Icon(Icons.check_rounded, color: c.cyan) : null,
              onTap: () {
                widget.data.defaultNotifyDaysBefore = options[i];
                Navigator.pop(ctx);
                setState(() {});
              },
            )),
            const SizedBox(height: 8),
          ]),
        );
      },
    );
  }

  void _confirmClear({required String title, required String message, required Future<void> Function() action}) {
    final c = widget.colors;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await action();
              if (ctx.mounted) Navigator.pop(ctx);
              widget.onChanged();
              if (mounted) setState(() {});
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Done.')));
              }
            },
            child: Text('Delete', style: TextStyle(color: c.danger, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text('Settings', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
        children: [
          _SectionLabel(c: c, text: 'Appearance'),
          _card(c, child: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Dark mode', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
            subtitle: Text('Switch between light and dark theme', style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted)),
            value: widget.isDark,
            activeColor: c.cyan,
            onChanged: (_) {
              widget.onToggleTheme();
              setState(() {});
            },
          )),

          _SectionLabel(c: c, text: 'Budget'),
          _card(c, child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: _iconBox(c, Icons.tune_rounded),
            title: Text('Monthly budget', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
            subtitle: Text(_currency.format(widget.data.budget), style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted)),
            trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
            onTap: _editBudget,
          )),

          _SectionLabel(c: c, text: 'Categories', sub: 'Add, hide, or remove expense & income categories'),
          _card(c, child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.remove_shopping_cart_rounded),
              title: Text('Expense categories', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CategoryManagerScreen(data: widget.data, colors: c, isIncome: false, onChanged: widget.onChanged),
              )).then((_) => setState(() {})),
            ),
            Divider(height: 1, color: c.border),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.payments_rounded),
              title: Text('Income categories', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => CategoryManagerScreen(data: widget.data, colors: c, isIncome: true, onChanged: widget.onChanged),
              )).then((_) => setState(() {})),
            ),
          ])),

          _SectionLabel(c: c, text: 'Notifications'),
          _card(c, child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.notifications_active_rounded),
              title: Text('Bill reminders', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              subtitle: Text(
                _notifGranted == null ? 'Tap to check permission' : (_notifGranted! ? 'Allowed on this device' : 'Not allowed — tap to enable'),
                style: GoogleFonts.dmSans(fontSize: 12, color: _notifGranted == false ? c.danger : c.textMuted),
              ),
              trailing: Icon(
                _notifGranted == true ? Icons.check_circle_rounded : Icons.chevron_right_rounded,
                color: _notifGranted == true ? c.success : c.textMuted,
              ),
              onTap: _checkNotifPermission,
            ),
            Divider(height: 1, color: c.border),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.schedule_rounded),
              title: Text('Default reminder timing', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              subtitle: Text(_reminderLabel(widget.data.defaultNotifyDaysBefore), style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted)),
              trailing: Icon(Icons.chevron_right_rounded, color: c.textMuted),
              onTap: _pickDefaultReminder,
            ),
          ])),

          _SectionLabel(c: c, text: 'Data', sub: 'These cannot be undone'),
          _card(c, child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.receipt_long_rounded, danger: true),
              title: Text('Clear all transactions', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              onTap: () => _confirmClear(
                title: 'Clear all transactions?',
                message: 'This deletes every transaction in your history. Bills and goals are not affected.',
                action: widget.data.clearTransactions,
              ),
            ),
            Divider(height: 1, color: c.border),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.event_repeat_rounded, danger: true),
              title: Text('Delete all bills', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              onTap: () => _confirmClear(
                title: 'Delete all bills?',
                message: 'This removes every recurring and one-time bill, and cancels their reminders. Past transactions stay in your history.',
                action: widget.data.clearRecurring,
              ),
            ),
            Divider(height: 1, color: c.border),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.savings_rounded, danger: true),
              title: Text('Delete all savings goals', style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
              onTap: () => _confirmClear(
                title: 'Delete all goals?',
                message: 'This removes every savings goal and its progress.',
                action: widget.data.clearGoals,
              ),
            ),
          ])),

          _SectionLabel(c: c, text: 'About'),
          _card(c, child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _iconBox(c, Icons.info_outline_rounded),
              title: Text('Tribby', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.text)),
              subtitle: Text('Personal finance tracker · v1.0.0', style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted)),
            ),
            Divider(height: 1, color: c.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                'Tribby started as a simple way to keep track of where money actually '
                'goes — bills, budgets, and a few goals worth saving for, without '
                'needing a spreadsheet. Thanks for using it.',
                style: GoogleFonts.dmSans(fontSize: 12.5, color: c.textMuted, height: 1.6),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12, top: 2),
                child: Text(
                  'Sincerely yours,\nZona',
                  textAlign: TextAlign.right,
                  style: GoogleFonts.dmSans(
                    fontSize: 12.5,
                    fontStyle: FontStyle.italic,
                    fontWeight: FontWeight.w600,
                    color: c.cyan,
                    height: 1.5,
                  ),
                ),
              ),
            ),
          ])),
        ],
      ),
    );
  }

  String _reminderLabel(int days) {
    switch (days) {
      case 0: return 'On the day';
      case 1: return '1 day before';
      case 7: return '1 week before';
      case 14: return '2 weeks before';
      default: return '$days days before';
    }
  }

  Widget _iconBox(AppColors c, IconData icon, {bool danger = false}) {
    final color = danger ? c.danger : c.cyan;
    return Container(
      width: 36, height: 36,
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Icon(icon, size: 18, color: color),
    );
  }

  Widget _card(AppColors c, {required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(16), border: Border.all(color: c.border),
      ),
      child: child,
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final AppColors c;
  final String text;
  final String? sub;
  const _SectionLabel({required this.c, required this.text, this.sub});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(text.toUpperCase(), style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w800, color: c.textMuted, letterSpacing: 0.6)),
        if (sub != null) ...[
          const SizedBox(height: 2),
          Text(sub!, style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted)),
        ],
      ]),
    );
  }
}

// ── Category manager (shared for expense & income) ────────────────────────

class CategoryManagerScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final bool isIncome;
  final VoidCallback onChanged;

  const CategoryManagerScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.isIncome,
    required this.onChanged,
  });

  @override
  State<CategoryManagerScreen> createState() => _CategoryManagerScreenState();
}

class _CategoryManagerScreenState extends State<CategoryManagerScreen> {
  void _addCategory() {
    final c = widget.colors;
    final nameCtrl = TextEditingController();
    String selectedEmoji = '📦';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: c.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 24 + MediaQuery.of(ctx).viewInsets.bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)))),
                Text('Add ${widget.isIncome ? 'Income' : 'Expense'} Category',
                    style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w800, color: c.text)),
                const SizedBox(height: 8),
                Text('Create a new category with a name and an icon.',
                    style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                const SizedBox(height: 20),
                TextField(
                  controller: nameCtrl,
                  style: GoogleFonts.dmSans(color: c.text),
                  decoration: const InputDecoration(labelText: 'Category name', hintText: 'e.g. Coffee, Gym, Subscriptions'),
                  autofocus: true,
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Text('Choose an icon:', style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                  const SizedBox(width: 12),
                  Expanded(child: _MiniEmojiPicker(
                    onEmojiSelected: (emoji) => setSheetState(() => selectedEmoji = emoji),
                    selectedEmoji: selectedEmoji,
                    colors: c,
                  )),
                ]),
                const SizedBox(height: 24),
                SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: () {
                      final name = nameCtrl.text.trim();
                      if (name.isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('Please enter a name.')));
                        return;
                      }
                      final before = widget.isIncome ? widget.data.customIncomeCategories.length : widget.data.customExpenseCategories.length;
                      if (widget.isIncome) {
                        widget.data.addCustomIncomeCategory(name, selectedEmoji);
                      } else {
                        widget.data.addCustomExpenseCategory(name, selectedEmoji);
                      }
                      final after = widget.isIncome ? widget.data.customIncomeCategories.length : widget.data.customExpenseCategories.length;
                      if (after == before) {
                        ScaffoldMessenger.of(ctx).showSnackBar(const SnackBar(content: Text('That category already exists.')));
                        return;
                      }
                      widget.onChanged();
                      setState(() {});
                      Navigator.pop(ctx);
                    },
                    child: Text('Add Category', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15)),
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

  void _confirmDelete(String category) {
    final c = widget.colors;
    final defaults = widget.isIncome ? defaultIncomeCategories : defaultExpenseCategories;
    final isDefault = defaults.contains(category);
    final message = isDefault
        ? 'This is a built-in category. It will be hidden from pickers, but you can bring it back any time.'
        : 'Remove "$category"?\n\nPast transactions keep this category — it just won\'t be offered for new ones.';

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
                widget.isIncome ? widget.data.hideIncomeCategory(category) : widget.data.hideExpenseCategory(category);
              } else {
                widget.isIncome ? widget.data.removeCustomIncomeCategory(category) : widget.data.removeCustomExpenseCategory(category);
              }
              Navigator.pop(ctx);
              widget.onChanged();
              setState(() {});
            },
            child: Text(isDefault ? 'Hide' : 'Delete', style: TextStyle(color: c.danger)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final cats = widget.isIncome ? widget.data.incomeCategories() : widget.data.expenseCategories();
    final customCats = widget.isIncome ? widget.data.customIncomeCategories : widget.data.customExpenseCategories;
    final hidden = widget.isIncome ? widget.data.hiddenIncomeCategories : widget.data.hiddenExpenseCategories;
    final defaults = widget.isIncome ? defaultIncomeCategories : defaultExpenseCategories;
    final hiddenDefaults = defaults.where((d) => hidden.contains(d)).toList();

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: Text(widget.isIncome ? 'Income Categories' : 'Expense Categories', style: GoogleFonts.dmSans(fontWeight: FontWeight.w800)),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addCategory,
        icon: const Icon(Icons.add_rounded),
        label: Text('Add', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          Container(
            decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
            child: Column(
              children: cats.asMap().entries.map((entry) {
                final i = entry.key;
                final cat = entry.value;
                final isCustom = customCats.any((e) => e['name'] == cat);
                final emoji = widget.data.getCategoryEmoji(cat);
                return Column(children: [
                  if (i > 0) Divider(height: 1, color: c.border),
                  ListTile(
                    leading: Container(
                      width: 32, height: 32,
                      decoration: BoxDecoration(color: c.cyan.withOpacity(0.12), borderRadius: BorderRadius.circular(9)),
                      child: Center(child: Text(emoji, style: const TextStyle(fontSize: 16))),
                    ),
                    title: Text(cat, style: GoogleFonts.dmSans(fontWeight: FontWeight.w600, color: c.text)),
                    subtitle: isCustom ? Text('Custom', style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted)) : null,
                    trailing: InkWell(
                      onTap: () => _confirmDelete(cat),
                      borderRadius: BorderRadius.circular(8),
                      child: Icon(Icons.delete_outline_rounded, size: 20, color: c.textMuted),
                    ),
                  ),
                ]);
              }).toList(),
            ),
          ),
          if (hiddenDefaults.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Hidden', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w800, color: c.textMuted, letterSpacing: 0.6)),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border)),
              child: Column(
                children: hiddenDefaults.asMap().entries.map((entry) {
                  final i = entry.key;
                  final cat = entry.value;
                  return Column(children: [
                    if (i > 0) Divider(height: 1, color: c.border),
                    ListTile(
                      leading: Icon(Icons.visibility_off_rounded, size: 18, color: c.textMuted),
                      title: Text(cat, style: GoogleFonts.dmSans(color: c.textMuted)),
                      trailing: TextButton(
                        onPressed: () {
                          widget.isIncome ? widget.data.unhideIncomeCategory(cat) : widget.data.unhideExpenseCategory(cat);
                          widget.onChanged();
                          setState(() {});
                        },
                        child: Text('Restore', style: GoogleFonts.dmSans(color: c.cyan, fontWeight: FontWeight.w700, fontSize: 12)),
                      ),
                    ),
                  ]);
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniEmojiPicker extends StatefulWidget {
  final Function(String) onEmojiSelected;
  final String selectedEmoji;
  final AppColors colors;

  const _MiniEmojiPicker({required this.onEmojiSelected, required this.selectedEmoji, required this.colors});

  @override
  State<_MiniEmojiPicker> createState() => _MiniEmojiPickerState();
}

class _MiniEmojiPickerState extends State<_MiniEmojiPicker> {
  static const _emojis = [
    '🎯', '💰', '🏠', '🚗', '✈️', '🎓', '💊', '🍔', '☕', '🛒',
    '📱', '💻', '🎮', '🎬', '🎵', '📚', '🏥', '💪', '❤️', '⭐',
    '🔥', '🎁', '💎', '🏦', '📈', '💳', '📊', '🧾', '🐾', '📦',
  ];

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _emojis.length,
        separatorBuilder: (_, __) => const SizedBox(width: 6),
        itemBuilder: (ctx, i) {
          final emoji = _emojis[i];
          final selected = emoji == widget.selectedEmoji;
          return GestureDetector(
            onTap: () => widget.onEmojiSelected(emoji),
            child: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(
                color: selected ? c.cyan.withOpacity(0.15) : c.cardLight,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: selected ? c.cyan : c.border),
              ),
              child: Center(child: Text(emoji, style: const TextStyle(fontSize: 17))),
            ),
          );
        },
      ),
    );
  }
}
