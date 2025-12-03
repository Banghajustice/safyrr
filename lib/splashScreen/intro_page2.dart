import 'package:flutter/material.dart';
import 'package:safyrr/splashScreen/intro_page3.dart';

class IntroPage2 extends StatelessWidget {
  const IntroPage2({super.key});

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return Scaffold(
      body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/on2.jpg', // Replace with your image asset path
              fit: BoxFit.cover,
            ),
          ),
      SafeArea(
        child: SingleChildScrollView( 
          child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: screenHeight,
                ),// Makes it scrollable
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24), // Added some padding
            child: Column(
              children: [
                const SizedBox(height: 15),
                const Text(
                  "Tous vos paiements. Une seule app.",
                  style: TextStyle(color: Colors.white, fontFamily: 'TimesNewRoman'),
                ),
                const SizedBox(height: 50),
                //Image.asset('assets/online-transactions.png'),
                const SizedBox(height: 25),
                const Text(
                  "Tous vos paiements. Une seule app.",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30, fontFamily: 'TimesNewRoman', color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    "Make fast, safe, and hassle-free payments from anywhere with safyrr Sarl.",
                    style: TextStyle(
                      fontFamily: 'TimesNewRoman',
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 60), // Reduced from 100
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const IntroPage3()),
                      );
                  },
                  child: const Text(
                    "NEXT",
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 20), // Optional: spacing at the bottom
              ],
            ),
          ),
        ),
      ),
      ),
        ],
      )
    );
  }
}