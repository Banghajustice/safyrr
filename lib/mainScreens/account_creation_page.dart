import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:safyrr/mainScreens/login_page.dart';
import 'package:safyrr/notifications/email_verification.dart';
import 'package:animated_text_kit/animated_text_kit.dart';

class AccountCreationPage extends StatefulWidget {
  const AccountCreationPage({super.key});

  @override
  State<AccountCreationPage> createState() => _AccountCreationPageState();
}

class _AccountCreationPageState extends State<AccountCreationPage>
    with TickerProviderStateMixin {
  late AnimationController _imageController;
  late Animation<Offset> _imageSlide;

  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _showCreateButton = false;
  bool _isLoading = false;

  // Field visibility states
  List<bool> _showFields = List.filled(5, false);

  // Hint animations triggers
  // 0: title, 1: subtitle, 2-5: field hints
  List<bool> _showHints = List.filled(6, false);

  final List<Map<String, dynamic>> _countries = [
    {'name': 'Cameroon', 'code': 'CM', 'currency': 'XAF', 'symbol': 'FCFA', 'flag': '🇨🇲'},
    {'name': 'United States', 'code': 'US', 'currency': 'USD', 'symbol': '\$', 'flag': '🇺🇸'},
    {'name': 'France', 'code': 'FR', 'currency': 'EUR', 'symbol': '€', 'flag': '🇫🇷'},
  ];

  Map<String, dynamic>? _selectedCountry;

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
    await _imageController.forward();

    // Title
    setState(() => _showHints[0] = true);
    await Future.delayed(const Duration(milliseconds: 1800));

    // Subtitle
    setState(() => _showHints[1] = true);
    await Future.delayed(const Duration(milliseconds: 2200));

    // Animate each field hint + field
    for (int i = 0; i < _showFields.length; i++) {
      setState(() => _showHints[i + 2] = true);
      await Future.delayed(const Duration(milliseconds: 1500));
      setState(() => _showFields[i] = true);
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  void _validateFields() {
    final allFilled = _usernameController.text.isNotEmpty &&
        _phoneController.text.isNotEmpty &&
        _emailController.text.isNotEmpty &&
        _passwordController.text.isNotEmpty &&
        _selectedCountry != null;
    setState(() => _showCreateButton = allFilled);
  }

  @override
  void dispose() {
    _imageController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget buildTextField(String label, bool isObscure,
      TextEditingController controller, TextInputType keyboardType, bool visible) {
    return AnimatedOpacity(
      opacity: visible ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 500),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: TextFormField(
          controller: controller,
          obscureText: isObscure,
          keyboardType: keyboardType,
          validator: (value) => value!.isEmpty ? 'Please enter $label' : null,
          decoration: InputDecoration(
            labelText: label,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
          onChanged: (_) => _validateFields(),
        ),
      ),
    );
  }

  Widget buildCountryDropdown() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: DropdownButtonFormField<Map<String, dynamic>>(
        decoration: InputDecoration(
          labelText: "Select Country",
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        ),
        value: _selectedCountry,
        items: _countries.map((country) {
          return DropdownMenuItem<Map<String, dynamic>>(
            value: country,
            child: Row(
              children: [
                Text(country['flag'], style: const TextStyle(fontSize: 18)),
                const SizedBox(width: 8),
                Text('${country['name']} (${country['symbol']})'),
              ],
            ),
          );
        }).toList(),
        onChanged: (value) {
          setState(() {
            _selectedCountry = value!;
            _validateFields();
          });
        },
        validator: (value) => value == null ? 'Please select a country' : null,
      ),
    );
  }

  Future<void> _createAccount() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);

    try {
      final auth = FirebaseAuth.instance;
      final userCredential = await auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      final user = userCredential.user;
      if (user != null) {
        await user.updateDisplayName(_usernameController.text.trim());
        await user.sendEmailVerification();

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'username': _usernameController.text.trim(),
          'phone': _phoneController.text.trim(),
          'email': _emailController.text.trim(),
          'balance': 0,
          'createdAt': FieldValue.serverTimestamp(),
          'country': _selectedCountry!['name'],
          'countryCode': _selectedCountry!['code'],
          'currency': _selectedCountry!['currency'],
          'currencySymbol': _selectedCountry!['symbol'],
        });

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const EmailVerificationScreen()),
        );
      }
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e.message ?? "Registration failed"),
        backgroundColor: Colors.red,
      ));
    } finally {
      setState(() => _isLoading = false);
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFFFFF),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  const Text("safyrrR SARL",
                      style: TextStyle(color: Colors.grey, fontFamily: 'TimesNewRoman')),
                  const SizedBox(height: 30),

                  // Animated Image
                  /*SlideTransition(
                    position: _imageSlide,
                    child: Image.asset('assets/simpson.png'),
                  ),
                  const SizedBox(height: 25),*/

                  // Title & Subtitle
                  buildAnimatedHint("Create Your Account", _showHints[0]),
                  const SizedBox(height: 10),
                  buildAnimatedHint(
                      "Get started in seconds. Sign up and manage your finances securely with safyrr Sarl.",
                      _showHints[1]),
                  const SizedBox(height: 20),

                  // Username Hint + Field
                  buildAnimatedHint("Your Username", _showHints[2]),
                  buildTextField("Username", false, _usernameController, TextInputType.text, _showFields[0]),

                  // Phone Hint + Field
                  buildAnimatedHint("Your Phone Number", _showHints[3]),
                  buildTextField("Phone Number", false, _phoneController, TextInputType.phone, _showFields[1]),

                  // Email Hint + Field
                  buildAnimatedHint("Your Email", _showHints[4]),
                  buildTextField("Email", false, _emailController, TextInputType.emailAddress, _showFields[2]),

                  // Password Hint + Field
                  buildAnimatedHint("Your Password", _showHints[5]),
                  buildTextField("Password", true, _passwordController, TextInputType.visiblePassword, _showFields[3]),

                  // Country Dropdown (always visible)
                  const SizedBox(height: 10),
                  buildCountryDropdown(),

                  const SizedBox(height: 30),

                  if (_showCreateButton)
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                      ),
                      onPressed: _isLoading ? null : _createAccount,
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text(
                              "CREATE ACCOUNT",
                              style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, fontFamily: 'TimesNewRoman'),
                            ),
                    ),

                  const SizedBox(height: 20),

                  GestureDetector(
                    onTap: () {
                      Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (context) => const LoginPage()),
                      );
                    },
                    child: const Text.rich(
                      TextSpan(
                        text: "Already have an Account? ",
                        style: TextStyle(color: Colors.grey),
                        children: [
                          TextSpan(
                            text: "Login.",
                            style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
