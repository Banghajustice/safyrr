import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import "package:flutter/material.dart";
import 'package:safyrr/bottomNavigation.dart';
import 'package:safyrr/chatScreen/chatbase_screen.dart';
import 'package:safyrr/mainScreens/bank_deposite_screen.dart';
import 'package:safyrr/mainScreens/bill_payment_screen.dart';
import 'package:safyrr/mainScreens/payment_screen.dart';
import 'package:safyrr/mainScreens/taxe_payment_screen.dart';
import 'package:safyrr/mainScreens/tv_bundle_screen.dart';
import 'package:safyrr/mainScreens/usdt_transfer_screen.dart';
import 'package:safyrr/mainScreens/withraw_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});


  @override
  // ignore: library_private_types_in_public_api
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const SingleChildScrollView( // <-- Make content scrollable
              child: Column(
                children: [
                  Header(),
                  Options(),
                  BannerSliderScreen(),
                  SizedBox(height: 80), // Extra space for BottomNavigation
                ],
              ),
            ),
            const Positioned(
              bottom: 0,
              right: 0,
              left: 0,
              child: BottomNavigation(),
            ),
            // Floating Chat Button - Positioned above the bottom navigation
            Positioned(
              bottom: 70, // Position above the bottom navigation
              right: 20,
              child: FloatingActionButton(
                onPressed: () {
                  // Navigate to the chat screen
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (context) => const ChatScreen()),
                  );
                },
                backgroundColor: Colors.brown, // Match your app theme
                foregroundColor: Colors.white,
                child: const Icon(Icons.chat, size: 28),
                elevation: 6,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}




class Header extends StatelessWidget {
  const Header({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Center(child: Text("User not logged in"));
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || !snapshot.data!.exists) {
          return const Center(child: CircularProgressIndicator());
        }

            final data = snapshot.data!.data() as Map<String, dynamic>;
            final username = data['username'] ?? 'User';
            final balance = (data['balance'] is num)
                ? (data['balance'] as num).toDouble()
                : double.tryParse(data['balance']?.toString() ?? '0') ?? 0.0;
            final currency = data['currency'] ?? 'currency';


        return Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.only(top: 20, left: 30, right: 30),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            image: const DecorationImage(
              image: AssetImage("assets/back4.png"), // Replace with your image
              fit: BoxFit.cover, // Ensures image covers the container
            ),
          ),
          child: Stack(
            children: [
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: Container(
                  height: 200,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.brown[500],
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(30),
                      topRight: Radius.circular(30),
                    ),
                    image: const DecorationImage(
                      image: AssetImage("assets/samaritain.jpeg"),
                      fit: BoxFit.fill,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Wallet",
                        style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const Text(
                        "balance",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "$currency ${balance.toStringAsFixed(2)}", // Always 2 decimal places
                        overflow: TextOverflow.ellipsis, // Prevents overflow
                        maxLines: 1, // Keeps it on one line
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26, // Slightly smaller for large numbers
                          fontWeight: FontWeight.w700,
                        ),
                      ),

                    ],
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "WELCOME $username",
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [],
                      ),
                      Container(
                        height: 60,
                        width: 50,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(60),
                          image: const DecorationImage(
                            image: AssetImage("assets/safyrrr.jpeg"),
                            fit: BoxFit.fill,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 160),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}



class Options extends StatelessWidget {
  const Options({super.key});

  Widget buildOption({
    required BuildContext context,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            height: 70,
            width: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(icon, color: Colors.brown, size: 40),
          ),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontFamily: 'TimesNewRoman')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 20),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 30,
        runSpacing: 20,
        children: [
          buildOption(
            context: context,
            icon: Icons.call_made,
            label: "Send Money",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const WithdrawalScreen()),
            ),
          ),
          buildOption(
            context: context,
            icon: Icons.add,
            label: "Add Money",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PaymentScreen()),
            ),
          ),
          
          buildOption(
            context: context,
            icon: Icons.receipt_long,
            label: "Bill Payment",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BillPaymentScreen()),
            ),
          ),
          buildOption(
            context: context,
            icon: Icons.live_tv,
            label: "TV Bundle",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TvBundleScreen()),
            ),
          ),
          buildOption(
            context: context,
            icon: Icons.account_balance_wallet,
            label: "Pay Taxes",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const TaxePaymentScreen()),
            ),
          ),
          buildOption(
            context: context,
            icon: Icons.currency_bitcoin,
            label: "USDT Transfer",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const UsdtTransferScreen()),
            ),
          ),
          buildOption(
            context: context,
            icon: Icons.currency_bitcoin,
            label: "BANK TRANSFER",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const BankDepositeScreen()),
            ),
          ),
          // ✅ NEW: Card Details Button
          
        ],
      ),
    );
  }
}

class BannerSliderScreen extends StatefulWidget {
  const BannerSliderScreen({super.key});

  @override
  State<BannerSliderScreen> createState() => _BannerSliderScreenState();
}

class _BannerSliderScreenState extends State<BannerSliderScreen> {
  final PageController _controller = PageController();
  int _currentPage = 0;
  Timer? _timer;

  final List<Map<String, String>> banners = [
    {
      "title": "Introducing",
      "subtitle": "SAFYRR VISA/Mastercards",
      "description": "Start your Digital Payments!",
      "image": "assets/banner.png",
    },
    {
      "title": "New Feature",
      "subtitle": "Virtual Wallets",
      "description": "Manage multiple currencies\nin one place!",
      "image": "assets/banner.png",
    },
    {
      "title": "Special Offer",
      "subtitle": "Zero Fees!",
      "description": "Enjoy free transfers until\nSeptember 30!",
      "image": "assets/banner.png",
    },
    {
      "title": "Security",
      "subtitle": "Encrypted Payments",
      "description": "Your data and funds are\nalways protected.",
      "image": "assets/banner.png",
    },
    {
      "title": "Get Support",
      "subtitle": "24/7 Chat Help",
      "description": "We’re here to help you\nanytime, anywhere.",
      "image": "assets/banner.png",
    },
    {
      "title": "Join Us",
      "subtitle": "Refer & Earn",
      "description": "Invite friends and earn\nloyalty points.",
      "image": "assets/banner.png",
    },
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 4), (Timer timer) {
      if (_currentPage < banners.length - 1) {
        _currentPage++;
      } else {
        _currentPage = 0;
      }
      _controller.animateToPage(
        _currentPage,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 230, // Fixed height to ensure visibility
      child: PageView.builder(
        controller: _controller,
        itemCount: banners.length,
        itemBuilder: (context, index) {
          final banner = banners[index];
          return BannerCard(
            title: banner["title"]!,
            subtitle: banner["subtitle"]!,
            description: banner["description"]!,
            imageAsset: banner["image"]!,
          );
        },
      ),
    );
  }
}


class BannerCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String description;
  final String imageAsset;

  const BannerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.imageAsset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          // 🟨 Text Section
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: Colors.black54, fontSize: 14)),
                Text(subtitle, style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Text(description, style: const TextStyle(color: Colors.black87, fontSize: 15)),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // 🖼️ Image Section
          Expanded(
            flex: 1,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Image.asset(
                imageAsset,
                fit: BoxFit.cover,
                height: 100,
              ),
            ),
          ),
        ],
      ),
    );
  }
}





