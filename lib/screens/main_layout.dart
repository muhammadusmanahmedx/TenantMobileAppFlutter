import 'package:flutter/material.dart';
import 'package:curved_navigation_bar/curved_navigation_bar.dart';

import '../services/data_cache_service.dart';
import '../services/ticket_cache_service.dart';

class MainLayout extends StatefulWidget {
  final Widget child;
  final int selectedIndex;

  const MainLayout({
    super.key,
    required this.child,
    required this.selectedIndex,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final DataCacheService _cache = DataCacheService();
  final TicketCacheService _ticketCache = TicketCacheService();

  @override
  void initState() {
    super.initState();
    _cache.preloadAllData();
    _ticketCache.initialize();
  }

  void _navigateToScreen(int index) {
    final routes = ['/services', '/chat', '/home', '/mess', '/payment'];

    if (index != widget.selectedIndex) {
      Navigator.of(context).pushReplacementNamed(
        routes[index],
        arguments: {'transition': 'instant'},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      extendBody: true,
      body: widget.child,
      bottomNavigationBar: CurvedNavigationBar(
        backgroundColor: Colors.white,
        color: const Color(0xff003d5c),
        buttonBackgroundColor: const Color(0xff003d5c),
        height: 60,
        animationDuration: const Duration(milliseconds: 400),
        animationCurve: Curves.easeInOutCubic,
        index: widget.selectedIndex,
        items: const <Widget>[
          Icon(Icons.list_alt, size: 28, color: Colors.white),
          Icon(Icons.engineering, size: 28, color: Colors.white),
          Icon(Icons.home, size: 30, color: Colors.white),
          Icon(Icons.menu_book, size: 28, color: Colors.white),
          Icon(Icons.account_balance_wallet, size: 28, color: Colors.white),
        ],
        onTap: _navigateToScreen,
      ),
    );
  }
}
