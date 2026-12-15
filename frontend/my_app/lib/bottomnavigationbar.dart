import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:my_app/AllowencPage.dart'; // Fixed the typo
import 'package:my_app/homepage.dart';
import 'package:my_app/mintAndBurn.dart';
import 'package:my_app/token_balance_screen.dart';
import 'package:my_app/token_transfer_screen.dart';
import 'package:my_app/simulation_credit_screen.dart';

class HomePage extends StatefulWidget {
  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _selectedIndex = 0;

  // List of screens to navigate between
  final List<Widget> _screens = [
    HomeScreen(),
    // CenterCardScreen(),
    SwapScreen(),
    AllowancePage(),
    const TokenBalanceScreen(),
    const TokenTransferScreen(),
    const SimulationCreditScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS)
        ? CupertinoTabScaffold(
            tabBar: CupertinoTabBar(
              activeColor: Colors.blue,
              inactiveColor: Colors.white,
              backgroundColor: Color.fromARGB(255, 17, 3, 54),
              items: const <BottomNavigationBarItem>[
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.home), label: 'Home'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.arrow_left_arrow_right), label: 'Mint & Burn'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.money_dollar_circle), label: 'D Transfer'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.checkmark_shield), label: 'Verify'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.paperplane), label: 'Send'),
                BottomNavigationBarItem(icon: Icon(CupertinoIcons.doc_text_search), label: 'Simulate'),
              ],
              currentIndex: _selectedIndex,
              onTap: _onItemTapped,
            ),
            tabBuilder: (context, index) {
              return CupertinoTabView(
                builder: (context) {
                  return _screens[index];
                },
              );
            },
          )
        : Scaffold(
            body: _screens[_selectedIndex],
            bottomNavigationBar: BottomNavigationBar(
              backgroundColor: Color.fromARGB(255, 28, 5, 92),
              currentIndex: _selectedIndex,
              unselectedItemColor: Colors.white,
              onTap: _onItemTapped,
              selectedItemColor: Colors.blue,
              items: const <BottomNavigationBarItem>[
                BottomNavigationBarItem(
                  icon: Icon(Iconsax.home),
                  label: 'Home',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Iconsax.send_1),
                  label: 'Mint & Burn',
                ),
                BottomNavigationBarItem(
                  icon: Icon(Iconsax.money),
                  label: 'D Transfer',
                ),
                BottomNavigationBarItem(icon: Icon(Icons.verified_user), label: 'Verify'),
                BottomNavigationBarItem(icon: Icon(Icons.send), label: 'Send'),
                BottomNavigationBarItem(icon: Icon(Icons.science_outlined), label: 'Simulate'),
              ],
            ),
          );
  }
}
