import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../data/data_manager.dart';
import '../models/recurring.dart';
import '../theme.dart';

class RecurringScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final VoidCallback onChanged;

  const RecurringScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.onChanged,
  });

  @override
  State<RecurringScreen> createState() => RecurringScreenState();
}

class RecurringScreenState extends State<RecurringScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);
  static final _dateFmt  = DateFormat('MMM d, yyyy');

  // 0 = All, 1 = Recurring, 2 = One-time
  int _filter = 0;

  void openAddForm({RecurringModel? editing}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: widget.colors.card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => _RecurringForm(
        data: widget.data,
        colors: widget.colors,
        editing: editing,
        onSaved: widget.onChanged,
      ),
    );
  }

  void _confirmDelete(RecurringModel rec) {
    final c = widget.colors;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove recurring item?'),
        content: Text(
          'Stop tracking "${rec.description}"?\n\n'
          'Previously generated transactions will remain in your history.\n'
          '${rec.enableNotification ? 'Notifications for this item will be cancelled.' : ''}',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              await widget.data.deleteRecurring(rec);
              if (ctx.mounted) Navigator.pop(ctx);
              widget.onChanged();
            },
            child: Text('Remove', style: TextStyle(color: c.danger)),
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
        final allItems = widget.data.recurring.values.toList()
          ..sort((a, b) => a.nextDate.compareTo(b.nextDate));

        double monthlyCost = 0;
        double oneTimeUpcoming = 0;
        int overdueCount = 0;
        final now = DateTime.now();
        for (final r in allItems) {
          final amt = r.amount.abs();
          if (r.oneTime) {
            oneTimeUpcoming += amt;
          } else {
            switch (r.interval) {
              case RecurInterval.daily:   monthlyCost += amt * 30;   break;
              case RecurInterval.weekly:  monthlyCost += amt * 4.33; break;
              case RecurInterval.monthly: monthlyCost += amt;        break;
              case RecurInterval.semiMonthly: monthlyCost += amt * 2; break;
              case RecurInterval.everyTwoMonths: monthlyCost += amt / 2; break;
              case RecurInterval.yearly:  monthlyCost += amt / 12;   break;
            }
          }
          if (r.nextDate.isBefore(now)) overdueCount++;
        }

        final items = switch (_filter) {
          1 => allItems.where((r) => !r.oneTime).toList(),
          2 => allItems.where((r) => r.oneTime).toList(),
          _ => allItems,
        };

        if (allItems.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(
                  width: 80, height: 80,
                  decoration: BoxDecoration(
                    color: c.cyan.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.event_repeat_rounded, size: 40, color: c.cyan.withOpacity(0.5)),
                ),
                const SizedBox(height: 20),
                Text('No bills yet',
                    style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w700, color: c.text)),
                const SizedBox(height: 10),
                Text(
                  'Add anything you need to pay or get paid — a repeating bill like rent or Netflix, or a one-off like a single invoice or a friend paying you back.',
                  style: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                ...[
                  (Icons.home_rounded,        'Rent / Mortgage',   'Monthly'),
                  (Icons.receipt_rounded,     'One-time invoice',  'One-time'),
                  (Icons.wifi_rounded,         'Internet',          'Monthly'),
                  (Icons.work_rounded,         'Salary',            'Monthly'),
                ].map((ex) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(children: [
                    Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: c.card, borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: c.border),
                      ),
                      child: Icon(ex.$1, size: 18, color: c.textMuted),
                    ),
                    const SizedBox(width: 12),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(ex.$2, style: GoogleFonts.dmSans(fontSize: 13, fontWeight: FontWeight.w600, color: c.text)),
                      Text(ex.$3, style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted)),
                    ]),
                  ]),
                )),
              ]),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
          children: [
            // ── Centralized summary ─────────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: c.card, borderRadius: BorderRadius.circular(18), border: Border.all(color: c.border),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    width: 40, height: 40,
                    decoration: BoxDecoration(color: c.cyan.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                    child: Icon(Icons.event_repeat_rounded, color: c.cyan, size: 20),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(
                        '${allItems.length} bill${allItems.length == 1 ? '' : 's'} tracked',
                        style: GoogleFonts.dmSans(fontSize: 14, fontWeight: FontWeight.w700, color: c.text),
                      ),
                      Text(
                        'Est. monthly recurring cost: ${_currency.format(monthlyCost)}',
                        style: GoogleFonts.dmSans(fontSize: 12, color: c.textMuted),
                      ),
                    ]),
                  ),
                ]),
                if (overdueCount > 0 || oneTimeUpcoming > 0) ...[
                  const Divider(height: 20),
                  Row(children: [
                    if (overdueCount > 0) ...[
                      Icon(Icons.warning_rounded, size: 14, color: c.danger),
                      const SizedBox(width: 4),
                      Text('$overdueCount overdue', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: c.danger)),
                    ],
                    if (overdueCount > 0 && oneTimeUpcoming > 0) const SizedBox(width: 16),
                    if (oneTimeUpcoming > 0) ...[
                      Icon(Icons.receipt_rounded, size: 14, color: c.purple),
                      const SizedBox(width: 4),
                      Text('${_currency.format(oneTimeUpcoming)} in one-time bills', style: GoogleFonts.dmSans(fontSize: 12, fontWeight: FontWeight.w700, color: c.purple)),
                    ],
                  ]),
                ],
              ]),
            ),

            // ── Filter tabs ──────────────────────────────────────────────
            Row(children: [
              Expanded(child: _FilterChip(label: 'All', count: allItems.length, selected: _filter == 0, c: c, onTap: () => setState(() => _filter = 0))),
              const SizedBox(width: 8),
              Expanded(child: _FilterChip(label: 'Recurring', count: allItems.where((r) => !r.oneTime).length, selected: _filter == 1, c: c, onTap: () => setState(() => _filter = 1))),
              const SizedBox(width: 8),
              Expanded(child: _FilterChip(label: 'One-time', count: allItems.where((r) => r.oneTime).length, selected: _filter == 2, c: c, onTap: () => setState(() => _filter = 2))),
            ]),
            const SizedBox(height: 14),

            if (items.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('Nothing in this filter yet.',
                      style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                ),
              )
            else
              ...items.map((rec) => _RecurringTile(
                rec: rec,
                c: c,
                data: widget.data,
                currency: _currency,
                dateFmt: _dateFmt,
                onTap: () => openAddForm(editing: rec),
                onDelete: () => _confirmDelete(rec),
              )),
          ],
        );
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final AppColors c;
  final VoidCallback onTap;
  const _FilterChip({required this.label, required this.count, required this.selected, required this.c, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? c.cyan.withOpacity(0.12) : c.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? c.cyan.withOpacity(0.5) : c.border),
        ),
        child: Center(
          child: Text('$label ($count)',
              style: GoogleFonts.dmSans(
                fontSize: 12, fontWeight: FontWeight.w700,
                color: selected ? c.cyan : c.textMuted,
              )),
        ),
      ),
    );
  }
}

// ── Recurring tile ────────────────────────────────────────────────────────────

class _RecurringTile extends StatelessWidget {
  final RecurringModel rec;
  final AppColors c;
  final DataManager data;
  final NumberFormat currency;
  final DateFormat dateFmt;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  const _RecurringTile({
    required this.rec,
    required this.c,
    required this.data,
    required this.currency,
    required this.dateFmt,
    required this.onTap,
    required this.onDelete,
  });

  IconData _categoryIcon(String cat) {
    final lower = cat.toLowerCase();
    if (lower.contains('food') || lower.contains('dining') || lower.contains('restaurant')) return Icons.restaurant_rounded;
    if (lower.contains('bill') || lower.contains('utility')) return Icons.receipt_long_rounded;
    if (lower.contains('transport') || lower.contains('car') || lower.contains('fuel')) return Icons.directions_car_rounded;
    if (lower.contains('shop') || lower.contains('market')) return Icons.shopping_bag_rounded;
    if (lower.contains('entertainment') || lower.contains('stream') || lower.contains('movie')) return Icons.play_circle_rounded;
    if (lower.contains('health') || lower.contains('med') || lower.contains('gym')) return Icons.favorite_rounded;
    if (lower.contains('salary') || lower.contains('income') || lower.contains('pay')) return Icons.work_rounded;
    if (lower.contains('home') || lower.contains('rent') || lower.contains('house')) return Icons.home_rounded;
    if (lower.contains('education') || lower.contains('school') || lower.contains('tuition')) return Icons.school_rounded;
    if (lower.contains('travel') || lower.contains('flight') || lower.contains('hotel')) return Icons.flight_rounded;
    if (lower.contains('phone') || lower.contains('mobile') || lower.contains('data')) return Icons.phone_android_rounded;
    if (lower.contains('internet') || lower.contains('wifi')) return Icons.wifi_rounded;
    if (lower.contains('subscription') || lower.contains('netflix') || lower.contains('spotify')) return Icons.subscriptions_rounded;
    if (lower.contains('freelance') || lower.contains('contract') || lower.contains('gig')) return Icons.computer_rounded;
    if (lower.contains('investment') || lower.contains('dividend') || lower.contains('stock')) return Icons.trending_up_rounded;
    if (lower.contains('business') || lower.contains('side')) return Icons.storefront_rounded;
    if (lower.contains('gift') || lower.contains('present')) return Icons.card_giftcard_rounded;
    if (lower.contains('refund') || lower.contains('return') || lower.contains('cashback')) return Icons.currency_exchange_rounded;
    return Icons.label_rounded;
  }

  @override
  Widget build(BuildContext context) {
    final isIncome  = rec.amount > 0;
    final dotColor  = categoryColor(
      rec.category,
      isIncome ? data.incomeCategories() : data.expenseCategories(),
    );
    final daysUntil = rec.nextDate.difference(DateTime.now()).inDays;

    String dueLabel;
    Color  dueColor;
    if (daysUntil < 0) {
      dueLabel = 'Overdue';
      dueColor = c.danger;
    } else if (daysUntil == 0) {
      dueLabel = 'Due today';
      dueColor = c.warning;
    } else if (daysUntil <= 3) {
      dueLabel = 'In $daysUntil day${daysUntil == 1 ? '' : 's'}';
      dueColor = c.warning;
    } else {
      dueLabel = dateFmt.format(rec.nextDate);
      dueColor = c.textMuted;
    }

    // Notification status
    final hasNotification = rec.enableNotification && rec.notificationId != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: c.border.withOpacity(0.6)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(
                color: dotColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: dotColor.withOpacity(0.2)),
              ),
              child: Icon(_categoryIcon(rec.category), size: 22, color: dotColor),
            ),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(rec.description,
                      style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14, color: c.text),
                      overflow: TextOverflow.ellipsis),
                ),
                if (hasNotification)
                  Icon(Icons.notifications_active_rounded,
                      size: 14, color: c.cyan),
              ]),
              const SizedBox(height: 4),
              Row(children: [
                _Chip(text: rec.oneTime ? 'One-time' : rec.interval.label, bg: rec.oneTime ? c.purple.withOpacity(0.12) : c.cardLight, color: rec.oneTime ? c.purple : c.textMuted),
                const SizedBox(width: 6),
                _Chip(text: rec.category, bg: dotColor.withOpacity(0.12), color: dotColor),
                if (rec.enableNotification) ...[
                  const SizedBox(width: 6),
                  _Chip(
                    text: '🔔 ${rec.notifyDaysBefore}d before',
                    bg: c.cyan.withOpacity(0.1),
                    color: c.cyan,
                  ),
                ],
              ]),
              const SizedBox(height: 4),
              Row(children: [
                Icon(Icons.schedule_rounded, size: 11, color: dueColor),
                const SizedBox(width: 3),
                Text(dueLabel, style: GoogleFonts.dmSans(fontSize: 11, color: dueColor, fontWeight: FontWeight.w600)),
              ]),
            ])),
            const SizedBox(width: 8),
            Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(
                '${isIncome ? '+' : '-'}${currency.format(rec.amount.abs())}',
                style: GoogleFonts.dmSans(
                  fontSize: 14, fontWeight: FontWeight.w800,
                  color: isIncome ? c.success : c.danger,
                ),
              ),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: onDelete,
                child: Icon(Icons.delete_outline_rounded, size: 18, color: c.textMuted),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  final Color bg, color;
  const _Chip({required this.text, required this.bg, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
      child: Text(text, style: GoogleFonts.dmSans(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
    );
  }
}

// ── Add/Edit recurring form ────────────────────────────────────────────────────

class _RecurringForm extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final RecurringModel? editing;
  final VoidCallback onSaved;
  const _RecurringForm({required this.data, required this.colors, this.editing, required this.onSaved});

  @override
  State<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<_RecurringForm> {
  final _descCtrl   = TextEditingController();
  final _amountCtrl = TextEditingController();
  final _catCtrl    = TextEditingController();
  bool _isIncome    = false;
  bool _oneTime     = false;
  RecurInterval _interval = RecurInterval.monthly;
  DateTime _nextDate = DateTime.now();
  bool _enableNotification = false;
  int _notifyDaysBefore = 1;

  static final _dateFmt = DateFormat('MMM d, yyyy');

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    if (e != null) {
      _descCtrl.text = e.description;
      _amountCtrl.text = e.amount.abs().toStringAsFixed(2);
      _catCtrl.text = e.category;
      _isIncome = e.amount > 0;
      _oneTime = e.oneTime;
      _interval = e.interval;
      _nextDate = e.nextDate;
      _enableNotification = e.enableNotification;
      _notifyDaysBefore = e.notifyDaysBefore;
    } else {
      // New bill: start from the user's preferred default (Settings).
      _notifyDaysBefore = widget.data.defaultNotifyDaysBefore;
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _catCtrl.dispose();
    super.dispose();
  }

  List<String> _getCategories() {
    return _isIncome
        ? widget.data.incomeCategories()
        : widget.data.expenseCategories();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.colors;
    final categories = _getCategories();
    final isEditing = widget.editing != null;

    return Padding(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 12,
        bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
          Center(child: Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(color: c.border, borderRadius: BorderRadius.circular(2)))),
          Text(isEditing ? 'Edit Bill' : 'New Bill',
              style: GoogleFonts.dmSans(fontSize: 20, fontWeight: FontWeight.w800, color: c.text)),
          const SizedBox(height: 4),
          Text(isEditing ? 'Update the details below' : 'A repeating bill/income, or a single one-off',
              style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
          const SizedBox(height: 20),

          // ── Repeats vs one-time ─────────────────────────────────────
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.cardLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border),
            ),
            child: Row(children: [
              Expanded(child: _repeatToggle(c, 'Repeats', false)),
              Expanded(child: _repeatToggle(c, 'One-time', true)),
            ]),
          ),
          const SizedBox(height: 14),

          TextField(
            controller: _descCtrl,
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(
                labelText: 'Description', hintText: 'e.g. Netflix, Rent, Salary'),
            autofocus: true,
          ),
          const SizedBox(height: 14),

          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: GoogleFonts.dmSans(color: c.text),
            decoration: const InputDecoration(labelText: 'Amount (₱)'),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: c.cardLight, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.border),
            ),
            child: Row(children: [
              Expanded(child: _toggle(c, 'Expense', false, c.danger)),
              Expanded(child: _toggle(c, 'Income',  true,  c.success)),
            ]),
          ),
          const SizedBox(height: 14),

          Autocomplete<String>(
            initialValue: TextEditingValue(text: _catCtrl.text),
            optionsBuilder: (value) {
              if (value.text.isEmpty) return categories;
              return categories.where(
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
                    height: 200,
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
                              style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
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
                style: GoogleFonts.dmSans(color: c.text),
                decoration: InputDecoration(
                  labelText: _isIncome ? 'Income category' : 'Expense category',
                  hintText: _isIncome ? 'e.g. Salary, Freelance…' : 'e.g. Food, Bills…',
                ),
              );
            },
          ),
          const SizedBox(height: 14),

          // Interval dropdown — only relevant when the bill repeats
          if (!_oneTime) ...[
          DropdownButtonFormField<RecurInterval>(
            value: _interval,
            style: GoogleFonts.dmSans(fontSize: 14, color: c.text, fontWeight: FontWeight.w500),
            dropdownColor: c.card,
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            decoration: InputDecoration(
              labelText: 'Repeats every',
              labelStyle: GoogleFonts.dmSans(color: c.textMuted),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: c.cyan, width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            ),
            icon: Icon(Icons.arrow_drop_down_rounded, color: c.textMuted),
            items: RecurInterval.values
                .map((i) => DropdownMenuItem(
                      value: i,
                      child: Text(i.label, style: GoogleFonts.dmSans(color: c.text)),
                    ))
                .toList(),
            onChanged: (v) => setState(() => _interval = v!),
          ),
          const SizedBox(height: 14),
          ],

          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Container(
              width: 36, height: 36,
              decoration: BoxDecoration(color: c.cyan.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
              child: Icon(Icons.calendar_today_rounded, color: c.cyan, size: 18),
            ),
            title: Text(_oneTime ? 'Due date' : 'Next date', style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
            subtitle: Text(_dateFmt.format(_nextDate),
                style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, color: c.text)),
            onTap: () async {
              final p = await showDatePicker(
                context: context,
                initialDate: _nextDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2040),
              );
              if (p != null) setState(() => _nextDate = p);
            },
          ),

          // Notification settings
          const Divider(height: 24),
          Row(children: [
            Expanded(
              child: Text('🔔 Reminder',
                  style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: c.text)),
            ),
            Switch(
              value: _enableNotification,
              onChanged: (v) => setState(() => _enableNotification = v),
              activeColor: c.cyan,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ]),
          if (_enableNotification) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.cardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: c.border),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Notify me',
                    style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted)),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(
                    child: DropdownButtonFormField<int>(
                      value: _notifyDaysBefore,
                      style: GoogleFonts.dmSans(fontSize: 14, color: c.text),
                      dropdownColor: c.card,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                      items: const [
                        DropdownMenuItem(value: 0, child: Text('On the day')),
                        DropdownMenuItem(value: 1, child: Text('1 day before')),
                        DropdownMenuItem(value: 2, child: Text('2 days before')),
                        DropdownMenuItem(value: 3, child: Text('3 days before')),
                        DropdownMenuItem(value: 7, child: Text('1 week before')),
                        DropdownMenuItem(value: 14, child: Text('2 weeks before')),
                      ],
                      onChanged: (v) => setState(() => _notifyDaysBefore = v!),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: c.cyan.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '📅 ${_dateFmt.format(_nextDate.subtract(Duration(days: _notifyDaysBefore)))}',
                      style: GoogleFonts.dmSans(fontSize: 12, color: c.cyan, fontWeight: FontWeight.w600),
                    ),
                  ),
                ]),
              ]),
            ),
          ],
          const SizedBox(height: 24),

          SizedBox(
            height: 54,
            child: ElevatedButton(
              onPressed: () async {
                final amt = double.tryParse(_amountCtrl.text.trim());
                if (_descCtrl.text.isEmpty || amt == null || amt <= 0 || _catCtrl.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Please fill in all fields.', style: GoogleFonts.dmSans())),
                  );
                  return;
                }
                final signedAmt = _isIncome ? amt : -amt;

                if (isEditing) {
                  await widget.data.updateRecurring(
                    widget.editing!,
                    description: _descCtrl.text.trim(),
                    amount: signedAmt,
                    category: _catCtrl.text.trim(),
                    interval: _interval,
                    nextDate: _nextDate,
                    enableNotification: _enableNotification,
                    notifyDaysBefore: _notifyDaysBefore,
                    oneTime: _oneTime,
                  );
                } else {
                  await widget.data.addRecurring(
                    description: _descCtrl.text.trim(),
                    amount: signedAmt,
                    category: _catCtrl.text.trim(),
                    interval: _interval,
                    nextDate: _nextDate,
                    enableNotification: _enableNotification,
                    notifyDaysBefore: _notifyDaysBefore,
                    oneTime: _oneTime,
                  );
                }
                widget.onSaved();
                if (mounted) Navigator.pop(context);
              },
              child: Text(isEditing ? 'Update Bill' : 'Save Bill',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w800, fontSize: 15)),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _repeatToggle(AppColors c, String label, bool value) {
    final selected = _oneTime == value;
    final accent = c.cyan;
    return GestureDetector(
      onTap: () => setState(() => _oneTime = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: selected ? Border.all(color: accent.withOpacity(0.35)) : null,
        ),
        child: Center(child: Text(label,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w700, fontSize: 13,
              color: selected ? accent : c.textMuted,
            ))),
      ),
    );
  }

  Widget _toggle(AppColors c, String label, bool value, Color accent) {
    final selected = _isIncome == value;
    return GestureDetector(
      onTap: () => setState(() => _isIncome = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? accent.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: selected ? Border.all(color: accent.withOpacity(0.35)) : null,
        ),
        child: Center(child: Text(label,
            style: GoogleFonts.dmSans(
              fontWeight: FontWeight.w700, fontSize: 13,
              color: selected ? accent : c.textMuted,
            ))),
      ),
    );
  }
}