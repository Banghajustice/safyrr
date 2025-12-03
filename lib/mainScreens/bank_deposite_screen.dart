import 'package:flutter/material.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class BankDepositeScreen extends StatefulWidget {
  const BankDepositeScreen({super.key});

  @override
  State<BankDepositeScreen> createState() => _BankDepositeScreenState();
}

class _BankDepositeScreenState extends State<BankDepositeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context); // 👈 Navigates back
          },
        ),
        title: const Text('Bank Transfer'),
        backgroundColor: Colors.white,
        elevation: 1,
        foregroundColor: Colors.black,
      ),
      body: Center(
        child: AnimatedTextKit(
          repeatForever: true,
          animatedTexts: [
            TyperAnimatedText(
              'Bank transfer Coming soon...',
              textStyle: const TextStyle(
                fontSize: 24.0,
                fontWeight: FontWeight.bold,
              ),
              speed: const Duration(milliseconds: 100),
            ),
          ],
        ),
      ),
    );
  }
}
