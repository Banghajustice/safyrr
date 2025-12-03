import 'package:flutter/material.dart';
import 'package:safyrr/mainScreens/account_creation_page.dart';

class IntroPage6 extends StatelessWidget {
  const IntroPage6({super.key});

   @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    return Scaffold(
       body: Stack(
        children: [
          // Background Image
          Positioned.fill(
            child: Image.asset(
              'assets/on6.png', // Replace with your image asset path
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
                  "Visualisez vos finances",
                  style: TextStyle(color: Colors.black, fontFamily: 'TimesNewRoman'),
                ),
                const SizedBox(height: 50),
                //Image.asset('assets/transfer-money.png'),
                const SizedBox(height: 25),
                const Text(
                  "Visualisez vos finances",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 30, fontFamily: 'TimesNewRoman', color: Colors.black),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    "Transformez vos petites économies quotidiennes en un futur solide.Visualisez vos finances en 3D avec nous.",
                    style: TextStyle(
                      fontFamily: 'TimesNewRoman',
                      color: Colors.black,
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
                        MaterialPageRoute(builder: (context) => const AccountCreationPage()),
                      );
                  },
                  child: const Text(
                    "S'inscrire",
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
       ),
    );
  }
}