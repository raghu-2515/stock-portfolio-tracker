import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'providers/portfolio_provider.dart';
import 'widgets/main_layout.dart';
import 'screens/dashboard_screen.dart';
import 'screens/upload_screen.dart';
import 'screens/advanced_analytics_screen.dart';
import 'screens/earnings_calendar_screen.dart';

void main() {
  runApp(const StockPortfolioTrackerApp());
}

class StockPortfolioTrackerApp extends StatelessWidget {
  const StockPortfolioTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => PortfolioProvider()),
      ],
      child: MaterialApp(
        title: 'Stock Portfolio Tracker',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFF667EEA),
            brightness: Brightness.light,
          ),
          textTheme: GoogleFonts.interTextTheme(),
        ),
        home: const MainScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  List<Widget> get _screens => [
    DashboardScreen(onNavigateTo: _navigateTo),
    const UploadScreen(),
    const AdvancedAnalyticsScreen(),
    const EarningsCalendarScreen(),
  ];

  void _navigateTo(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  final List<String> _titles = [
    'Dashboard',
    'Upload Portfolio',
    'Analytics',
    'Earnings Calendar',
  ];

  @override
  Widget build(BuildContext context) {
    return MainLayout(
      title: _titles[_selectedIndex],
      selectedIndex: _selectedIndex,
      onNavigationChanged: _navigateTo,
      child: _screens[_selectedIndex],
    );
  }
}
