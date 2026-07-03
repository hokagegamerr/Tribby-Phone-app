import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/data_manager.dart';
import '../theme.dart';
import '../screens/dashboard_screen.dart';
import '../screens/transactions_screen.dart';
import '../screens/budget_screen.dart';
import '../screens/recurring_screen.dart';
import '../screens/onboarding_screen.dart';
import '../screens/settings_screen.dart';

class NavShell extends StatefulWidget {
  final DataManager data;
  final VoidCallback onToggleTheme;

  const NavShell({
    super.key,
    required this.data,
    required this.onToggleTheme,
  });

  @override
  State<NavShell> createState() => _NavShellState();
}

class _NavShellState extends State<NavShell> {
  int _index = 0;
  bool _onboardingDone = false;

  final _budgetKey = GlobalKey<BudgetScreenState>();
  final _recurKey  = GlobalKey<RecurringScreenState>();

  @override
  void initState() {
    super.initState();
    // Onboarding is done once the user has set a budget or added a transaction
    _onboardingDone = widget.data.transactions.isNotEmpty ||
        widget.data.budget != 20000.0 ||
        widget.data.goals.isNotEmpty;
  }

  void _refresh() => setState(() {});

  void _completeOnboarding() {
    setState(() => _onboardingDone = true);
  }

  void _onDestinationSelected(int i) {
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  static const _labels = ['Overview', 'Transactions', 'Budget', 'Bills'];

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    final isDark = c == AppColors.dark;

    // Show onboarding for brand new users
    if (!_onboardingDone) {
      return OnboardingScreen(
        data: widget.data,
        colors: c,
        onComplete: _completeOnboarding,
      );
    }

    final screens = [
      DashboardScreen(data: widget.data, colors: c, onChanged: _refresh),
      TransactionsScreen(data: widget.data, colors: c, onChanged: _refresh),
      BudgetScreen(key: _budgetKey, data: widget.data, colors: c, onChanged: _refresh),
      RecurringScreen(key: _recurKey, data: widget.data, colors: c, onChanged: _refresh),
    ];

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        title: Text(
          _labels[_index],
          style: GoogleFonts.dmSans(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: c.text,
            letterSpacing: -0.4,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.settings_outlined,
              color: c.textMuted,
              size: 22,
            ),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => SettingsScreen(
                  data: widget.data,
                  colors: c,
                  isDark: isDark,
                  onToggleTheme: widget.onToggleTheme,
                  onChanged: _refresh,
                ),
              ),
            ),
            tooltip: 'Settings',
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: IndexedStack(index: _index, children: screens),
      floatingActionButton: _buildFab(context, c),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      bottomNavigationBar: _buildNavBar(c),
    );
  }

  Widget _buildNavBar(AppColors c) {
    return Container(
      decoration: BoxDecoration(
        color: c.card,
        border: Border(top: BorderSide(color: c.border, width: 0.5)),
      ),
      child: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _onDestinationSelected,
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard_rounded),
            label: 'Overview',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Transactions',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings_rounded),
            label: 'Budget',
          ),
          NavigationDestination(
            icon: Icon(Icons.event_repeat_outlined),
            selectedIcon: Icon(Icons.event_repeat_rounded),
            label: 'Bills',
          ),
        ],
      ),
    );
  }

  Widget? _buildFab(BuildContext context, AppColors c) {
    switch (_index) {
      case 0:
      case 1:
        return FloatingActionButton.extended(
          onPressed: () => TransactionForm.show(
            context,
            data: widget.data,
            colors: c,
            onSaved: _refresh,
          ),
          icon: const Icon(Icons.add_rounded),
          label: Text('Add', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
          tooltip: 'Add transaction',
        );
      case 2:
        return FloatingActionButton.extended(
          onPressed: () => _budgetKey.currentState?.openAddGoal(),
          icon: const Icon(Icons.add_rounded),
          label: Text('New Goal', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        );
      case 3:
        return FloatingActionButton.extended(
          onPressed: () => _recurKey.currentState?.openAddForm(),
          icon: const Icon(Icons.add_rounded),
          label: Text('Add Bill', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
        );
      default:
        return null;
    }
  }
}