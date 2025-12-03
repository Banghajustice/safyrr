import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:safyrr/homepage.dart';
import 'package:safyrr/mainScreens/account_creation_page.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> with TickerProviderStateMixin {
  late AnimationController _imageController;
  late Animation<Offset> _imageSlide;

  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool isLoading = false;

  // Field visibility states
  List<bool> _showFields = [false, false];
  // Hint typing triggers
  List<bool> _showHints = [false, false, false, false]; // title, subtitle, emailHint, passwordHint
  bool _showLoginButton = false;

  @override
  void initState() {
    super.initState();

    // Image Animation
    _imageController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _imageSlide = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _imageController, curve: Curves.easeOut));

    _startAnimations();
  }

  Future<void> _startAnimations() async {
    // Slide in image
    await _imageController.forward();

    // Animate Title
    setState(() => _showHints[0] = true);
    await Future.delayed(const Duration(milliseconds: 1500));

    // Animate Subtitle
    setState(() => _showHints[1] = true);
    await Future.delayed(const Duration(milliseconds: 2000));

    // Animate Email Hint + Field
    setState(() => _showHints[2] = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    setState(() => _showFields[0] = true);
    await Future.delayed(const Duration(milliseconds: 500));

    // Animate Password Hint + Field
    setState(() => _showHints[3] = true);
    await Future.delayed(const Duration(milliseconds: 1000));
    setState(() => _showFields[1] = true);
    await Future.delayed(const Duration(milliseconds: 500));

    // Show Login Button
    setState(() => _showLoginButton = true);
  }

  @override
  void dispose() {
    _imageController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget buildTextField(String label, bool isObscure, TextEditingController controller, bool visible) {
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: TextFormField(
          controller: controller,
          obscureText: isObscure,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
    );
  }

  Widget buildAnimatedHint(String text, bool show) {
    return show
        ? Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: AnimatedTextKit(
              animatedTexts: [
                TypewriterAnimatedText(
                  text,
                  textStyle: const TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                      fontFamily: 'TimesNewRoman',
                      fontWeight: FontWeight.w500),
                  speed: const Duration(milliseconds: 50),
                ),
              ],
              totalRepeatCount: 1,
              pause: Duration.zero,
              displayFullTextOnTap: true,
            ),
          )
        : const SizedBox(height: 0);
  }

  void _handleLogin() async {
    String email = _emailController.text.trim();
    String password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all fields.")),
      );
      return;
    }
    setState(() => isLoading = true);

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user != null && user.emailVerified) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please verify your email before logging in.")),
        );
        await FirebaseAuth.instance.signOut();
      }
    } on FirebaseAuthException catch (e) {
      String message = "Login failed";
      if (e.code == 'user-not-found') {
        message = "No user found for that email.";
      } else if (e.code == 'wrong-password') {
        message = "Incorrect password.";
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (_) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("An unexpected error occurred.")),
      );
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              children: [
                const SizedBox(height: 20),
                const Text("safyrrR SARL", style: TextStyle(color: Colors.grey, fontFamily: 'TimesNewRoman')),
                const SizedBox(height: 30),

                // Animated Image
                /*SlideTransition(
                  position: _imageSlide,
                  child: Image.asset('assets/simpson.png'),
                ),
                const SizedBox(height: 25),*/

                // Title
                buildAnimatedHint("Welcome Back", _showHints[0]),
                const SizedBox(height: 10),

                // Subtitle
                buildAnimatedHint("Login to continue using safyrr Sarl", _showHints[1]),
                const SizedBox(height: 20),

                // Email Hint + Field
                buildAnimatedHint("Your Email", _showHints[2]),
                buildTextField("Email", false, _emailController, _showFields[0]),

                // Password Hint + Field
                buildAnimatedHint("Your Password", _showHints[3]),
                buildTextField("Password", true, _passwordController, _showFields[1]),

                const SizedBox(height: 30),

                if (_showLoginButton)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: isLoading ? null : _handleLogin,
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            "LOGIN",
                            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'TimesNewRoman'),
                          ),
                  ),

                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () {
                    Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (context) => const AccountCreationPage()),
                    );
                  },
                  child: const Text.rich(
                    TextSpan(
                      text: "Don't have an account? ",
                      style: TextStyle(color: Colors.grey),
                      children: [
                        TextSpan(
                          text: "Create one.",
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
