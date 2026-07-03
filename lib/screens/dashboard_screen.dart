import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../data/data_manager.dart';
import '../theme.dart';
import '../widgets/bar_chart.dart';
import '../widgets/category_pie.dart';
import 'transactions_screen.dart';

class DashboardScreen extends StatefulWidget {
  final DataManager data;
  final AppColors colors;
  final VoidCallback onChanged;

  const DashboardScreen({
    super.key,
    required this.data,
    required this.colors,
    required this.onChanged,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static final _currency = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final c = widget.colors;

    return ListenableBuilder(
      listenable: widget.data,
      builder: (context, _) {
        final income    = widget.data.totalIncome();
        final expenses  = widget.data.totalExpenses();
        final balance   = income - expenses;
        final budget    = widget.data.budget;
        final usage     = budget > 0 ? (expenses / budget * 100) : 0.0;
        final monthly   = widget.data.monthlyTotals(months: 5);
        final catSpend  = widget.data.spendingByCategoryThisMonth();
        final goalSaved = widget.data.goals.values.fold(0.0, (s, g) => s + g.current);
        final isEmpty   = widget.data.transactions.isEmpty;

        return RefreshIndicator(
          onRefresh: () async => widget.onChanged(),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            children: [
              // ── Hero balance card ───────────────────────────────────────
              _HeroCard(balance: balance, income: income, expenses: expenses, c: c),
              const SizedBox(height: 20),

              // ── Quick stats ─────────────────────────────────────────────
              Row(children: [
                Expanded(child: _QuickStat(
                  icon: Icons.pie_chart_rounded,
                  label: 'Budget Used',
                  value: '${usage.toStringAsFixed(0)}%',
                  accent: usage >= 90 ? c.danger : (usage >= 70 ? c.warning : c.success),
                  c: c,
                )),
                const SizedBox(width: 12),
                Expanded(child: _QuickStat(
                  icon: Icons.savings_rounded,
                  label: 'Total Saved',
                  value: _currency.format(goalSaved),
                  accent: c.cyan,
                  c: c,
                )),
              ]),
              const SizedBox(height: 20),

              // ── Alerts ─────────────────────────────────────────────────
              ..._buildAlerts(c, expenses, budget, catSpend),

              // ── Empty state (first-time user after onboarding) ──────────
              if (isEmpty) ...[
                _EmptyDashboard(c: c, onAdd: () => TransactionForm.show(
                  context, data: widget.data, colors: c, onSaved: widget.onChanged,
                )),
              ] else ...[
                // ── Cash flow chart ───────────────────────────────────────
                _SectionCard(
                  c: c,
                  title: 'Cash Flow',
                  subtitle: 'Income vs Expenses — last 5 months',
                  icon: Icons.bar_chart_rounded,
                  child: monthly.isEmpty
                      ? _Empty(c: c, text: 'Add transactions to see trends')
                      : CashFlowBarChart(
                          data: monthly,
                          incomeColor: c.success,
                          expenseColor: c.danger,
                          labelColor: c.textMuted,
                        ),
                ),

                // ── Spending breakdown ────────────────────────────────────
                _SectionCard(
                  c: c,
                  title: 'Spending Breakdown',
                  subtitle: 'By category this month',
                  icon: Icons.donut_large_rounded,
                  child: catSpend.isEmpty
                      ? _Empty(c: c, text: 'No expenses recorded this month')
                      : _buildDonut(c, catSpend),
                ),

                // ── Footer summary ────────────────────────────────────────
                _FooterSummary(data: widget.data, c: c),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildDonut(AppColors c, Map<String, double> catSpend) {
    // Use expenseCategories() instead of allCategories()
    final allCats = widget.data.expenseCategories();
    final sorted  = catSpend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total   = sorted.fold<double>(0, (s, e) => s + e.value);
    final slices  = sorted.map((e) => PieSlice(
      label: e.key, value: e.value, color: categoryColor(e.key, allCats),
    )).toList();
    return CategoryDonut(
      slices: slices, centerText: _currency.format(total),
      textColor: c.text, centerColor: c.text,
    );
  }

  List<Widget> _buildAlerts(AppColors c, double expenses, double budget, Map<String, double> catSpend) {
    final alerts = <Widget>[];

    if (budget > 0) {
      final u = expenses / budget;
      if (u >= 1.0) {
        alerts.add(_AlertBanner(c: c, color: c.danger, icon: Icons.warning_rounded,
          text: 'Overall budget exceeded (${(u * 100).toStringAsFixed(0)}% used)'));
      } else if (u >= 0.8) {
        alerts.add(_AlertBanner(c: c, color: c.warning, icon: Icons.info_rounded,
          text: 'You\'re at ${(u * 100).toStringAsFixed(0)}% of your monthly budget'));
      }
    }

    for (final entry in widget.data.categoryBudgets.entries) {
      final spent = catSpend[entry.key] ?? 0;
      final limit = entry.value;
      if (limit <= 0) continue;
      final u = spent / limit;
      if (u >= 1.0) {
        alerts.add(_AlertBanner(c: c, color: c.danger, icon: Icons.warning_rounded,
          text: '"${entry.key}" budget exceeded (${(u * 100).toStringAsFixed(0)}%)'));
      } else if (u >= 0.8) {
        alerts.add(_AlertBanner(c: c, color: c.warning, icon: Icons.info_rounded,
          text: '"${entry.key}" at ${(u * 100).toStringAsFixed(0)}% of its budget'));
      }
    }

    for (final g in widget.data.goals.values) {
      if (g.isComplete) {
        alerts.add(_AlertBanner(c: c, color: c.success, icon: Icons.celebration_rounded,
          text: 'Goal "${g.name}" completed!'));
      }
    }

    if (alerts.isEmpty) return [];
    return [...alerts.take(5), const SizedBox(height: 8)];
  }
}

// ── Empty dashboard ───────────────────────────────────────────────────────────

class _EmptyDashboard extends StatelessWidget {
  final AppColors c;
  final VoidCallback onAdd;
  const _EmptyDashboard({required this.c, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(
              color: c.cyan.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.add_chart_rounded, size: 36, color: c.cyan),
          ),
          const SizedBox(height: 20),
          Text(
            'Your dashboard is ready',
            style: GoogleFonts.dmSans(fontSize: 18, fontWeight: FontWeight.w800, color: c.text),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Add your first transaction and your spending charts and insights will appear here automatically.',
            style: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted, height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: onAdd,
              icon: const Icon(Icons.add_rounded),
              label: Text('Add first transaction',
                  style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
          const SizedBox(height: 20),
          // Mini guide
          ...[
            (Icons.receipt_long_rounded,   'Use Transactions tab to log spending and income'),
            (Icons.savings_rounded,         'Set savings goals in the Budget tab'),
            (Icons.event_repeat_rounded,    'Automate bills in the Bills tab'),
          ].map((tip) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(children: [
              Icon(tip.$1, size: 18, color: c.textMuted),
              const SizedBox(width: 12),
              Expanded(child: Text(tip.$2,
                  style: GoogleFonts.dmSans(fontSize: 13, color: c.textMuted))),
            ]),
          )),
        ],
      ),
    );
  }
}

// ── Sub-widgets ───────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final double balance, income, expenses;
  final AppColors c;
  const _HeroCard({required this.balance, required this.income, required this.expenses, required this.c});

  static final _fmt = NumberFormat.currency(symbol: '₱', decimalDigits: 2);

  @override
  Widget build(BuildContext context) {
    final isPositive = balance >= 0;
    final isDark = c == AppColors.dark;
    // This gradient used to be the same two hardcoded dark colors
    // in both themes, so switching to light mode left one loud dark-teal
    // card sitting on an otherwise light screen. Now it's derived from the
    // active theme's own accent colors.
    final gradientColors = isPositive
        ? (isDark
            ? [const Color(0xFF00ACC1), const Color(0xFF006064)]
            : [c.cyan, Color.lerp(c.cyan, Colors.black, 0.45)!])
        : (isDark
            ? [const Color(0xFFB71C1C), const Color(0xFF880E4F)]
            : [c.danger, Color.lerp(c.danger, Colors.black, 0.45)!]);
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: (isPositive ? c.cyan : c.danger).withOpacity(0.25),
            blurRadius: 20, offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Current Balance',
            style: GoogleFonts.dmSans(fontSize: 13, color: Colors.white60, fontWeight: FontWeight.w500)),
        const SizedBox(height: 6),
        Text(
          _fmt.format(balance),
          style: GoogleFonts.dmSans(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white),
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: _HeroStat(
            icon: Icons.south_west_rounded, label: 'Income',
            value: _fmt.format(income), color: Colors.greenAccent,
          )),
          Container(width: 1, height: 36, color: Colors.white.withOpacity(0.2)),
          Expanded(child: _HeroStat(
            icon: Icons.north_east_rounded, label: 'Expenses',
            value: _fmt.format(expenses), color: Colors.redAccent.shade100, alignRight: true,
          )),
        ]),
      ]),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color color;
  final bool alignRight;
  const _HeroStat({required this.icon, required this.label, required this.value, required this.color, this.alignRight = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(left: alignRight ? 16 : 0, right: alignRight ? 0 : 16),
      child: Column(
        crossAxisAlignment: alignRight ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: alignRight ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              if (!alignRight) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
              Text(label, style: GoogleFonts.dmSans(fontSize: 11, color: Colors.white60, fontWeight: FontWeight.w500)),
              if (alignRight) ...[const SizedBox(width: 4), Icon(icon, size: 12, color: color)],
            ],
          ),
          const SizedBox(height: 2),
          Text(value,
              style: GoogleFonts.dmSans(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
              overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }
}

class _QuickStat extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color accent;
  final AppColors c;
  const _QuickStat({required this.icon, required this.label, required this.value, required this.accent, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.border),
      ),
      child: Row(children: [
        Container(
          width: 38, height: 38,
          decoration: BoxDecoration(color: accent.withOpacity(0.12), borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: accent, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted, fontWeight: FontWeight.w500)),
          const SizedBox(height: 2),
          Text(value, style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w800, color: c.text), overflow: TextOverflow.ellipsis),
        ])),
      ]),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final AppColors c;
  final String title, subtitle;
  final IconData icon;
  final Widget child;
  const _SectionCard({required this.c, required this.title, required this.subtitle, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.card, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, size: 16, color: c.cyan),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 14, color: c.text)),
            Text(subtitle, style: GoogleFonts.dmSans(fontSize: 11, color: c.textMuted)),
          ])),
        ]),
        const SizedBox(height: 14),
        child,
      ]),
    );
  }
}

class _AlertBanner extends StatelessWidget {
  final AppColors c;
  final Color color;
  final IconData icon;
  final String text;
  const _AlertBanner({required this.c, required this.color, required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.4)),
      ),
      child: Row(children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 10),
        Expanded(child: Text(text,
            style: GoogleFonts.dmSans(color: color, fontWeight: FontWeight.w600, fontSize: 13))),
      ]),
    );
  }
}

class _Empty extends StatelessWidget {
  final AppColors c;
  final String text;
  const _Empty({required this.c, required this.text});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 80,
      child: Center(child: Text(text, style: GoogleFonts.dmSans(color: c.textMuted, fontSize: 13))),
    );
  }
}

class _FooterSummary extends StatelessWidget {
  final DataManager data;
  final AppColors c;
  const _FooterSummary({required this.data, required this.c});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.cardLight, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.border),
      ),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _FooterItem(icon: Icons.receipt_long_rounded, label: 'Transactions', value: '${data.transactions.length}', c: c),
        Container(width: 1, height: 32, color: c.border),
        _FooterItem(icon: Icons.flag_rounded, label: 'Goals', value: '${data.goals.length}', c: c),
        Container(width: 1, height: 32, color: c.border),
        _FooterItem(icon: Icons.repeat_rounded, label: 'Recurring', value: '${data.recurring.length}', c: c),
      ]),
    );
  }
}

class _FooterItem extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final AppColors c;
  const _FooterItem({required this.icon, required this.label, required this.value, required this.c});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Icon(icon, size: 16, color: c.cyan),
      const SizedBox(height: 4),
      Text(value, style: GoogleFonts.dmSans(fontSize: 16, fontWeight: FontWeight.w800, color: c.text)),
      Text(label, style: GoogleFonts.dmSans(fontSize: 10, color: c.textMuted)),
    ]);
  }
}