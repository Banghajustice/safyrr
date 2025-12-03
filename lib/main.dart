import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:safyrr/mainScreens/login_page.dart';
import 'package:safyrr/splashScreen/intro_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyAdc3__XE156ajezwdTiG3770-ATNyguSU",
      appId: "1:47401731110:android:88b960da28bab275cf92e7",
      messagingSenderId: "47401731110",
      projectId: "prepaid-hub",
      storageBucket: "prepaid-hub.firebasestorage.app",
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Safyrr',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const LogoScreen(), // 👈 First show logo + play sound
    );
  }
}

class LogoScreen extends StatefulWidget {
  const LogoScreen({super.key});

  @override
  State<LogoScreen> createState() => _LogoScreenState();
}

class _LogoScreenState extends State<LogoScreen> {
  final AudioPlayer _audioPlayer = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _playSoundThenNavigate();
  }

  Future<void> _playSoundThenNavigate() async {
    try {
      // 👇 Play startup.mp3 from assets folder
      await _audioPlayer.play(AssetSource('sound/startup.mp3'));

      // 👇 Listen for sound completion
      _audioPlayer.onPlayerComplete.listen((event) {
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => const AuthGate()),
          );
        }
      });
    } catch (e) {
      debugPrint("❌ Error playing startup sound: $e");
      // In case of error, still navigate
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const AuthGate()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 👇 Your app logo (make sure it's in assets/logo.png)
            Image.asset(
              'assets/sayrr.jpg',
              width: 180,
              height: 180,
            ),
            const SizedBox(height: 20),
            const Text(
              "Welcome to Safyrr",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w500,
                color: Colors.blueAccent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      return const LoginPage(); // 👤 Already logged in
    } else {
      return const IntroPage(); // 🔐 Show intro/onboarding
    }
  }
}
