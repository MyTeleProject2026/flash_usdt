import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:my_app/homepage.dart';
import 'package:my_app/token_balance_screen.dart';
import 'package:my_app/token_transfer_screen.dart';
import 'package:my_app/simulation_credit_screen.dart';
import 'package:my_app/allowance_screen.dart';
import 'package:my_app/mintAndBurn.dart';
import 'package:my_app/custom_token_inspection_screen.dart';
import 'package:my_app/tron_portfolio_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;
  late final List<Widget> _screens = [
    HomeScreen(onNavigate: _onItemTapped),
    const TokenBalanceScreen(),
    const TokenTransferScreen(),
    const SimulationCreditScreen(),
    const AllowanceScreen(),
    const SwapScreen(),
    const CustomTokenInspectionScreen(),
    const TronPortfolioScreen(),
  ];

  void _onItemTapped(int index) {
    if (index < 0 || index >= _screens.length) return;
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    const items = <BottomNavigationBarItem>[
      BottomNavigationBarItem(icon: Icon(Iconsax.home), label: 'Home'),
      BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Verify'),
      BottomNavigationBarItem(icon: Icon(Icons.send), label: 'Send'),
      BottomNavigationBarItem(icon: Icon(Icons.science_outlined), label: 'Simulate'),
      BottomNavigationBarItem(icon: Icon(Icons.approval_outlined), label: 'Allowance'),
      BottomNavigationBarItem(icon: Icon(Icons.science), label: 'Contract Lab'),
      BottomNavigationBarItem(icon: Icon(Icons.manage_search), label: 'Custom Inspect'),
      BottomNavigationBarItem(icon: Icon(Icons.pie_chart_outline), label: 'Portfolio'),
    ];
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return CupertinoTabScaffold(
        tabBar: CupertinoTabBar(activeColor: Colors.blue, inactiveColor: Colors.white,
          backgroundColor: const Color(0xFF110336), items: items,
          currentIndex: _selectedIndex, onTap: _onItemTapped),
        tabBuilder: (context, index) => CupertinoTabView(builder: (context) => _screens[index]),
      );
    }
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: BottomNavigationBar(type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF1C055C), currentIndex: _selectedIndex,
        unselectedItemColor: Colors.white, selectedItemColor: Colors.lightBlueAccent,
        onTap: _onItemTapped, items: items),
    );
  }
}