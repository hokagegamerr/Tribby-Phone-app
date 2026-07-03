import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'data/data_manager.dart';
import 'services/notification_service.dart';
import 'theme.dart';
import 'widgets/nav_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DataManager.init();
  final data = DataManager();
  await data.open();
  runApp(TribbyApp(data: data));
  // Ask for notification permission once the app is up and running, so
  // scheduled bill reminders actually have permission to fire. This used
  // to never get called anywhere in the app.
  WidgetsBinding.instance.addPostFrameCallback((_) {
    NotificationService().requestPermission();
  });
}

class TribbyApp extends StatefulWidget {
  final DataManager data;
  const TribbyApp({super.key, required this.data});

  @override
  State<TribbyApp> createState() => _TribbyAppState();
}

class _TribbyAppState extends State<TribbyApp> {
  late bool _isDark;

  @override
  void initState() {
    super.initState();
    _isDark = widget.data.themeName == 'dark';
  }

  void _toggleTheme() {
    setState(() {
      _isDark = !_isDark;
      widget.data.themeName = _isDark ? 'dark' : 'light';
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tribby',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _isDark ? ThemeMode.dark : ThemeMode.light,
      home: NavShell(
        data: widget.data,
        onToggleTheme: _toggleTheme,
      ),
    );
  }

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final c = isDark ? AppColors.dark : AppColors.light;
    final seed = isDark ? const Color(0xFF00E5FF) : const Color(0xFF0097A7);

    final textTheme = GoogleFonts.dmSansTextTheme(
      ThemeData(brightness: brightness).textTheme,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: brightness),
      textTheme: textTheme,
      scaffoldBackgroundColor: c.background,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.card,
        labelStyle: GoogleFonts.dmSans(color: c.textMuted, fontSize: 14),
        hintStyle: GoogleFonts.dmSans(color: c.textMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.border),
        ),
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
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.card,
        surfaceTintColor: Colors.transparent,
        indicatorColor: c.cyan.withOpacity(0.15),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return IconThemeData(color: c.cyan, size: 24);
          }
          return IconThemeData(color: c.textMuted, size: 22);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final base = GoogleFonts.dmSans(fontSize: 11);
          if (states.contains(WidgetState.selected)) {
            return base.copyWith(color: c.cyan, fontWeight: FontWeight.w700);
          }
          return base.copyWith(color: c.textMuted, fontWeight: FontWeight.w500);
        }),
        elevation: 0,
        shadowColor: Colors.transparent,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.background,
        foregroundColor: c.text,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        centerTitle: true,
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: c.text,
          letterSpacing: -0.3,
        ),
        iconTheme: IconThemeData(color: c.textMuted, size: 22),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.cyan,
        foregroundColor: Colors.black,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.cyan,
          foregroundColor: Colors.black,
          elevation: 0,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: GoogleFonts.dmSans(fontWeight: FontWeight.w700, fontSize: 15),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.card,
        selectedColor: c.cyan.withOpacity(0.15),
        labelStyle: GoogleFonts.dmSans(fontSize: 13),
        side: BorderSide(color: c.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      // Use DialogThemeData instead of DialogTheme (Flutter 3.44+)
      dialogTheme: DialogThemeData(
        backgroundColor: c.card,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        titleTextStyle: GoogleFonts.dmSans(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
        contentTextStyle: GoogleFonts.dmSans(fontSize: 14, color: c.textMuted),
      ),
    );
  }
}