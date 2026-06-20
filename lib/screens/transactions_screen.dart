import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../data/data_manager.dart';
import '../models/transaction.dart';
import '../theme.dart';

enum _TypeFilter { all, income, expense }
enum _SortMode { dateNewest, dateOldest, amountHigh, amountLow, category }

class TransactionsScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final VoidCallback onChanged;

  const TransactionsScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.onChanged,
  });

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);
  static final _dateFmt  = DateFormat('MMM d, yyyy');

  String _search = '';
  String _categoryFilter = 'All';
  _TypeFilter _typeFilter = _TypeFilter.all;
  _SortMode   _sort       = _SortMode.dateNewest;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.colors;

    return ListenableBuilder(
      listenable: widget.data,
      builder: (context, _) {
        final filtered = _filteredSorted();
        final totalIncome  = filtered.where((t) => t.amount > 0).fold(0.0, (s, t) => s + t.amount);
        final totalExpense = filtered.where((t) => t.amount < 0).fold(0.0, (s, t) => s + t.amount.abs());

        return Column(
          children: [
            // ── Filter header ──────────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: c.background,
                border: Border(bottom: BorderSide(color: c.border, width: 0.5)),
              ),
              child: Column(children: [
                TextField(
                  style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
                  decoration: InputDecoration(
                    hintText: 'Search transactions…',
                    hintStyle: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted),
                    prefixIcon: Icon(Icons.search_rounded, color: c.textMuted, size: 20),
                    filled: true,
                    fillColor: c.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => setState(() => _search = v),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _typeChip(c, 'All',     _TypeFilter.all),
                    const SizedBox(width: 6),
                    _typeChip(c, 'Income',  _TypeFilter.income),
                    const SizedBox(width: 6),
                    _typeChip(c, 'Expense', _TypeFilter.expense),
                    const SizedBox(width: 14),
                    Container(width: 1, height: 20, color: c.border),
                    const SizedBox(width: 14),
                    DropdownButton<String>(
                      value: _categoryFilter,
                      underline: const SizedBox(),
                      icon: Icon(Icons.arrow_drop_down_rounded, color: c.textMuted, size: 22),
                      style: GoogleFonts.dmSans(fontSize: 13, color: c.text, fontWeight: FontWeight.w500),
                      dropdownColor: c.card,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(12),
                      items: ['All', ..._getFilterCategories()]
                          .map((e) => DropdownMenuItem(
                                value: e,
                                child: Text(e, style: GoogleFonts.dmSans(fontSize: 13, color: c.text)),
                              ))
                          .toList(),
                      onChanged: (v) => setState(() => _categoryFilter = v ?? 'All'),
                    ),
                    const SizedBox(width: 14),
                    Container(width: 1, height: 20, color: c.border),
                    const SizedBox(width: 14),
                    DropdownButton<_SortMode>(
                      value: _sort,
                      underline: const SizedBox(),
                      icon: Icon(Icons.sort_rounded, color: c.textMuted, size: 20),
                      style: GoogleFonts.dmSans(fontSize: 13, color: c.text, fontWeight: FontWeight.w500),
                      dropdownColor: c.card,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(12),
                      items: const [
                        DropdownMenuItem(value: _SortMode.dateNewest, child: Text('Newest')),
                        DropdownMenuItem(value: _SortMode.dateOldest, child: Text('Oldest')),
                        DropdownMenuItem(value: _SortMode.amountHigh, child: Text('Amount ↓')),
                        DropdownMenuItem(value: _SortMode.amountLow,  child: Text('Amount ↑')),
                        DropdownMenuItem(value: _SortMode.category,   child: Text('Category')),
                      ],
                      onChanged: (v) => setState(() => _sort = v ?? _SortMode.dateNewest),
                    ),
                  ]),
                ),
              ]),
            ),

            // ── Summary strip ──────────────────────────────────────────────
            if (filtered.isNotEmpty)
              Container(
                color: c.cardLight,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${filtered.length} transaction${filtered.length == 1 ? '' : 's'}',
                      style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted),
                    ),
                    Row(children: [
                      Text('+${_currency.format(totalIncome)}',
                          style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: c.success)),
                      const SizedBox(width: 10),
                      Text('−${_currency.format(totalExpense)}',
                          style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w600, color: c.danger)),
                    ]),
                  ],
                ),
              ),

            // ── Transaction list ───────────────────────────────────────────
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                itemCount: filtered.isEmpty ? 1 : filtered.length,
                itemBuilder: (context, i) {
                  if (filtered.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.only(top: 80),
                      child: Center(
                        child: Column(children: [
                          Icon(Icons.receipt_long_rounded, size: 56, color: c.border),
                          const SizedBox(height: 12),
                          Text('No transactions found',
                              style: GoogleFonts.dmSans(color: c.textMuted, fontSize: 14)),
                        ]),
                      ),
                    );
                  }
                  return _TxTile(t: filtered[i], c: c, data: widget.data, onEdit: () => _openForm(editing: filtered[i]), onDelete: () => _confirmDelete(filtered[i]));
                },
              ),
            ),
          ],
        );
      },
    );
  }

  // Helper to get categories based on current filter
  List<String> _getFilterCategories() {
    if (_typeFilter == _TypeFilter.income) {
      return widget.data.incomeCategories();
    } else if (_typeFilter == _TypeFilter.expense) {
      return widget.data.expenseCategories();
    } else {
      // All: combine both
      final all = <String>{};
      all.addAll(widget.data.incomeCategories());
      all.addAll(widget.data.expenseCategories());
      return all.toList()..sort();
    }
  }

  Widget _typeChip(AppColors c, String label, _TypeFilter value) {
    final selected = _typeFilter == value;
    return FilterChip(
      label: Text(label,
          style: GoogleFonts.dmSans(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? c.cyan : c.textMuted,
          )),
      selected: selected,
      onSelected: (_) => setState(() => _typeFilter = value),
      showCheckmark: false,
      selectedColor: c.cyan.withOpacity(0.12),
      backgroundColor: c.card,
      side: BorderSide(color: selected ? c.cyan : c.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
    );
  }

  List<TxModel> _filteredSorted() {
    var list = widget.data.transactions.values.toList();
    if (_typeFilter == _TypeFilter.income)  list = list.where((t) => t.amount > 0).toList();
    if (_typeFilter == _TypeFilter.expense) list = list.where((t) => t.amount < 0).toList();
    if (_categoryFilter != 'All') list = list.where((t) => t.category == _categoryFilter).toList();
    if (_search.trim().isNotEmpty) {
      final q = _search.trim().toLowerCase();
      list = list.where((t) => t.description.toLowerCase().contains(q)).toList();
    }
    switch (_sort) {
      case _SortMode.dateNewest: list.sort((a, b) => b.date.compareTo(a.date));
      case _SortMode.dateOldest: list.sort((a, b) => a.date.compareTo(b.date));
      case _SortMode.amountHigh: list.sort((a, b) => b.amount.abs().compareTo(a.amount.abs()));
      case _SortMode.amountLow:  list.sort((a, b) => a.amount.abs().compareTo(b.amount.abs()));
      case _SortMode.category:   list.sort((a, b) => a.category.toLowerCase().compareTo(b.category.toLowerCase()));
    }
    return list;
  }

  void _confirmDelete(TxModel t) => showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete transaction?'),
      content: Text('Remove "${t.description}"? This cannot be undone.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        TextButton(
          onPressed: () async {
            await widget.data.deleteTransaction(t);
            if (ctx.mounted) Navigator.pop(ctx);
            widget.onChanged();
          },
          child: Text('Delete', style: TextStyle(color: widget.colors.danger)),
        ),
      ],
    ),
  );

  void _openForm({TxModel? editing}) => TransactionForm.show(
    context,
    data: widget.data,
    colors: widget.colors,
    editing: editing,
    onSaved: widget.onChanged,
  );
}

// ─────────────────────────────────────────────────────────────────────────────
// Transaction tile
// ─────────────────────────────────────────────────────────────────────────────

class _TxTile extends StatelessWidget {
  final TxModel t;
  final AppColors c;
  final DataManager data;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);
  static final _dateFmt  = DateFormat('MMM d, yyyy');

  const _TxTile({
    required this.t,
    required this.c,
    required this.data,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isIncome = t.amount > 0;
    final amountColor = isIncome ? c.success : c.danger;
    final dotColor = categoryColor(t.category, isIncome ? data.incomeCategories() : data.expenseCategories());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onEdit,
        onLongPress: onDelete,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: amountColor.withOpacity(0.10),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: amountColor.withOpacity(0.18)),
              ),
              child: Center(
                child: Text(categoryEmoji(t.category),
                    style: const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.description,
                    style: GoogleFonts.dmSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: c.text,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: dotColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        t.category,
                        style: GoogleFonts.dmSans(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: dotColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _dateFmt.format(t.date),
                      style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted),
                    ),
                  ]),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isIncome ? '+' : '−'}${_currency.format(t.amount.abs())}',
                  style: GoogleFonts.dmSans(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: onDelete,
                  child: Icon(Icons.delete_outline_rounded, size: 16, color: c.textMuted),
                ),
              ],
            ),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Transaction form (dynamic categories + taller dropdown)
// ─────────────────────────────────────────────────────────────────────────────

class TransactionForm extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final TxModel? editing;
  final VoidCallback onSaved;

  const TransactionForm({
    super.key,
    required this.data,
    required this.colors,
    required this.editing,
    required this.onSaved,
  });

  static void show(
    BuildContext context, {
    required DataManager data,
    required AppColors colors,
    TxModel? editing,
    required VoidCallback onSaved,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: colors.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => TransactionForm(
        data: data, colors: colors, editing: editing, onSaved: onSaved,
      ),
    );
  }

  @override
  State<TransactionForm> createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  late TextEditingController _descCtrl;
  late TextEditingController _amountCtrl;
  late TextEditingController _catCtrl;
  bool _isIncome = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _descCtrl   = TextEditingController(text: e?.description ?? '');
    _amountCtrl = TextEditingController(text: e != null ? e.amount.abs().toStringAsFixed(2) : '');
    _catCtrl    = TextEditingController(text: e?.category ?? '');
    _isIncome   = e != null ? e.amount > 0 : false;
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _catCtrl.dispose();
    super.dispose();
  }

  // Get the appropriate category list based on income/expense
  List<String> _getCategories() {
    return _isIncome
        ? widget.data.incomeCategories()
        : widget.data.expenseCategories();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;

    return Container(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 12,
        bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                width: 36, height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: c.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              widget.editing != null ? 'Edit Transaction' : 'New Transaction',
              style: GoogleFonts.dmSans(
                fontSize: 20, fontWeight: FontWeight.w800, color: c.text,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _amountCtrl,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: _isIncome ? c.success : c.danger,
              ),
              decoration: InputDecoration(
                hintText: '0.00',
                hintStyle: GoogleFonts.dmSans(
                  fontSize: 36, fontWeight: FontWeight.w900, color: c.border,
                ),
                prefixText: '₱ ',
                prefixStyle: GoogleFonts.dmSans(
                  fontSize: 28, fontWeight: FontWeight.w700,
                  color: (_isIncome ? c.success : c.danger).withOpacity(0.6),
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
              ),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              autofocus: widget.editing == null,
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: c.cardLight,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: Row(children: [
                Expanded(child: _toggleOption(c, 'Expense', false, c.danger)),
                Expanded(child: _toggleOption(c, 'Income',  true,  c.success)),
              ]),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _descCtrl,
              style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
              decoration: InputDecoration(
                labelText: 'What was this for?',
                hintText: 'e.g. Coffee, Groceries…',
                labelStyle: GoogleFonts.dmSans(color: c.textMuted),
              ),
            ),
            const SizedBox(height: 14),
            // ⭐ Dynamic category autocomplete with TALLER dropdown
            Autocomplete<String>(
              initialValue: TextEditingValue(text: _catCtrl.text),
              optionsBuilder: (value) {
                if (value.text.isEmpty) return _getCategories();
                return _getCategories().where(
                  (cat) => cat.toLowerCase().contains(value.text.toLowerCase()),
                );
              },
              onSelected: (v) => _catCtrl.text = v,
              optionsViewBuilder: (context, onSelected, options) {
                return Align(
                  alignment: Alignment.topLeft,
                  child: Material(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: c.border),
                    ),
                    child: SizedBox(
                      height: 200, // ⭐ Much taller dropdown
                      width: MediaQuery.of(context).size.width - 80,
                      child: ListView.builder(
                        padding: EdgeInsets.zero,
                        itemCount: options.length,
                        itemBuilder: (context, index) {
                          final option = options.elementAt(index);
                          return InkWell(
                            onTap: () => onSelected(option),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: Text(
                                option,
                                style: GoogleFonts.dmSans(
                                  fontSize: 14,
                                  color: c.text,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                );
              },
              fieldViewBuilder: (ctx, controller, focusNode, onSubmit) {
                controller.text = _catCtrl.text;
                controller.addListener(() => _catCtrl.text = controller.text);
                return TextField(
                  controller: controller,
                  focusNode: focusNode,
                  style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
                  decoration: InputDecoration(
                    labelText: _isIncome ? 'Income category' : 'Expense category',
                    hintText: _isIncome ? 'e.g. Salary, Freelance…' : 'e.g. Food, Bills…',
                    labelStyle: GoogleFonts.dmSans(color: c.textMuted),
                  ),
                );
              },
            ),
            const SizedBox(height: 28),
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: c.cyan,
                  foregroundColor: Colors.black,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  widget.editing != null ? 'Save Changes' : 'Add Transaction',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _toggleOption(AppColors c, String label, bool value, Color accent) {
    final selected = _isIncome == value;
    return GestureDetector(
      onTap: () => setState(() => _isIncome = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: accent.withOpacity(0.4)) : null,
        ),
        child: Center(
          child: Text(
            label,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: selected ? accent : c.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _save() async {
    final desc   = _descCtrl.text.trim();
    final amtStr = _amountCtrl.text.trim();
    final cat    = _catCtrl.text.trim();

    if (desc.isEmpty || amtStr.isEmpty || cat.isEmpty) {
      _showError('Please fill in all fields.');
      return;
    }
    final amt = double.tryParse(amtStr);
    if (amt == null || amt <= 0) {
      _showError('Enter a valid amount greater than zero.');
      return;
    }
    final signedAmt = _isIncome ? amt.abs() : -amt.abs();

    if (widget.editing != null) {
      await widget.data.updateTransaction(
        widget.editing!, description: desc, amount: signedAmt, category: cat,
      );
    } else {
      await widget.data.addTransaction(
        description: desc, amount: signedAmt, category: cat,
      );
    }
    widget.onSaved();
    if (mounted) Navigator.pop(context);
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg, style: GoogleFonts.dmSans())));
  }
}