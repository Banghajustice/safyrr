// ignore: file_names
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:safyrr/chatScreen/chat_screen.dart';
import 'package:safyrr/homepage.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';
import 'package:safyrr/profile/profile_screen.dart';

class BottomNavigation extends StatefulWidget {
  const BottomNavigation({super.key});

  @override
  // ignore: library_private_types_in_public_api
  _BottomNavigationState createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  int _currentIndex = 0;
 


  final List<IconData> _icons = [
    Icons.home_rounded,
    Icons.chat_bubble_outline,
    Icons.notifications,
    Icons.person,
  ];

  final List<String> _labels = [
    "Home",
    "Chat",
    "Inbox",
    "Profile",
  ];

  late List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    final String currentUserId = FirebaseAuth.instance.currentUser?.uid ?? '';
    const String adminAccountId = 'oy7j2FTE3hh2mVWrnyT60QrQ6J03'; // replace with your real Admin UID

    _pages = [
      const HomePage(),
       ChatScreen(
        adminId: adminAccountId, 
        userId: currentUserId,
        
        ), // ✅ Call your chat screen directly
      const TransactionScreen(),
      UserProfileScreen(userId: currentUserId),
    ];
  }


  void _onTap(int index) {
    if (index != _currentIndex) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => _pages[index]),
      );
    }

    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(_icons.length, (index) {
          final isActive = index == _currentIndex;
          return GestureDetector(
            onTap: () => _onTap(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isActive ? const Color(0xff24675B).withOpacity(0.1) : Colors.transparent,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    height: isActive ? 30 : 24,
                    width: isActive ? 30 : 24,
                    child: Icon(
                      _icons[index],
                      color: isActive ? const Color(0xff24675B) : Colors.grey,
                      size: isActive ? 28 : 24,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _labels[index],
                    style: TextStyle(
                      fontSize: 12,
                      color: isActive ? const Color(0xff24675B) : Colors.grey,
                      fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                    ),
                  )
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
