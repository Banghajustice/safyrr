import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:safyrr/card_screens/card_details_screen.dart';
import 'package:safyrr/custom_card_widget.dart';
import 'package:safyrr/homepage.dart';

class CardCreationScreen extends StatefulWidget {
  const CardCreationScreen({super.key});

  @override
  State<CardCreationScreen> createState() => _CardCreationScreenState();
}

class _CardCreationScreenState extends State<CardCreationScreen> {
  bool _isAgreed = false;
  bool _isLoading = false;
  final TextEditingController _cardIdController = TextEditingController();
  double userBalance = 0.0;
  static const int exchangeRate = 696;
  final int expectedInput = 6;
  String uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  String? _selectedCardType;
  final FlutterSecureStorage secureStorage = const FlutterSecureStorage();

  @override
  void initState() {
    super.initState();
    _fetchUserBalance();
    _cardIdController.addListener(_handleInputChange);
  }

  void _fetchUserBalance() async {
    if (uid.isEmpty) return;
    final snapshot =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (snapshot.exists) {
      setState(() {
        userBalance = snapshot.data()?['balance']?.toDouble() ?? 0.0;
      });
    }
  }

  void _handleInputChange() {
    setState(() {});
  }

  @override
  void dispose() {
    _cardIdController.dispose();
    super.dispose();
  }

  bool get _showPaymentDetails {
    return _cardIdController.text.trim() == expectedInput.toString();
  }

 Widget _buildCardOption(String type) {
  final isSelected = _selectedCardType == type;

  return LayoutBuilder(
    builder: (context, constraints) {
      final cardWidth = constraints.maxWidth; // use parent's available width

      return GestureDetector(
        onTap: () {
          setState(() {
            _selectedCardType = type;
          });
        },
        child: Container(
          width: cardWidth, // stretch to available width
          padding: const EdgeInsets.all(8),
          margin: const EdgeInsets.symmetric(vertical: 8), // add vertical spacing
          decoration: BoxDecoration(
            border: Border.all(
              color: isSelected ? Colors.blue : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: CustomCardWidget(
            balance: '0\$',
            cardNumber: 'XXXX XXXX XXXX XXXX',
            expiry: 'XX / XX',
            cardType: type,
            firstName: 'CARD',
            lastName: 'HOLDER',
          ),
        ),
      );
    },
  );
}



 Future<void> _createCard() async {
  setState(() => _isLoading = true);

  try {
    final user = FirebaseAuth.instance.currentUser;
    final userEmail = user?.email;

    if (userEmail == null) {
      Fluttertoast.showToast(
        msg: 'User not authenticated.',
        backgroundColor: Colors.red,
      );
      setState(() => _isLoading = false);
      return;
    }

    // 🔍 Fetch the first KYC document where the email field matches
    final kycSnapshot = await FirebaseFirestore.instance
        .collection("kyc_submissions")
        .where("email", isEqualTo: userEmail)
        .limit(1)
        .get();

    if (kycSnapshot.docs.isEmpty) {
      Fluttertoast.showToast(
        msg: 'Please go to Profile and submit your KYC before creating a card.',
        backgroundColor: Colors.red,
      );
      setState(() => _isLoading = false);
      return;
    }

    final kycData = kycSnapshot.docs.first.data();
    final email = kycData['email'];
    

    if (email == null) {
      Fluttertoast.showToast(
        msg: 'Incomplete KYC data. Please resubmit.',
        backgroundColor: Colors.red,
      );
      setState(() => _isLoading = false);
      return;
    }

    final uri = Uri.parse('https://sandbox.rovicc.com/api/v1/cards/create');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization':
          'Bearer rv_sandbox_9ddf6ec5621f11f40768518602ddd4736ea9d4d01bf047ed',
    };
    final body = jsonEncode({
      'card_brand': _selectedCardType,
      'initial_funding_amount_usd': 3.00,
      'customer_email': email,
    });

    final response = await http.post(uri, headers: headers, body: body);
    debugPrint('🔃 Status Code: ${response.statusCode}');
    debugPrint('📦 Raw Response Body: ${response.body}');

    if (response.statusCode == 201) {
      final result = jsonDecode(response.body);
      final Map<String, dynamic> data = Map<String, dynamic>.from(result['data']);

      if (data['card_id'] != null) {
        // Save to Firestore
        final uid = FirebaseAuth.instance.currentUser?.uid;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('cards')
            .doc(data['card_id'].toString())
            .set(data.map((key, value) => MapEntry(key, value.toString())));

        Fluttertoast.showToast(
          msg: 'Card created successfully.',
          backgroundColor: Colors.green,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => CardDetailsScreen(
              cardType: _selectedCardType!,
            ),
          ),
        );
      } else {
        Fluttertoast.showToast(
          msg: 'Unexpected API response. No card ID.',
          backgroundColor: Colors.orange,
        );
      }
    } else {
      Fluttertoast.showToast(
        msg: 'Card creation failed. Please try again.',
        backgroundColor: Colors.red,
      );
    }
  } catch (e) {
    Fluttertoast.showToast(
      msg: 'Error: $e',
      backgroundColor: Colors.red,
    );
    debugPrint('❌ Exception: $e');
  } finally {
    setState(() => _isLoading = false);
  }
}



  @override
  Widget build(BuildContext context) {
    final xafAmount = exchangeRate * expectedInput;
    const totalCardCharge = '1\$';
    const totalPayable = 6 * exchangeRate;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Card'),
        backgroundColor: const Color(0xFF6993FF),
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const HomePage()),
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your Balance: ${userBalance.toStringAsFixed(2)} XAF',
                  style:
                      const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Select a Card Type:',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 12),
                Column(
                  children: [
                    _buildCardOption("Visa"),
                    _buildCardOption("MasterCard"),
                  ],
                ),
                const SizedBox(height: 24),
                if (_selectedCardType != null) ...[
                  const Text('• The Card Cost \$5 and \$3 is required to activate.'),
                  const Text('• Bank charges \$1 per transaction.'),
                  const Text('• Leave \$1 minimum balance in your card always.'),
                  const Text('• Input \$3 to generate your card.'),
                  const Text(
                      '• KYC verification is required before you can create a card.'),
                  const SizedBox(height: 20),
                  TextField(
                    controller: _cardIdController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Insert \$3',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Checkbox(
                        value: _isAgreed,
                        onChanged: (value) {
                          setState(() => _isAgreed = value ?? false);
                        },
                      ),
                      const Expanded(
                        child: Text(
                          'I agree to the terms above.',
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: (_isAgreed && _showPaymentDetails)
                        ? _createCard
                        : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 40, vertical: 15),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Create My Card',
                        style: TextStyle(fontSize: 18)),
                  ),
                  const SizedBox(height: 20),
                  if (_showPaymentDetails)
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _buildInfoRow('Card Amount:', 'XAF $xafAmount'),
                            const Divider(),
                            _buildInfoRow(
                                'Exchange Rate:', '1 USD = $exchangeRate XAF'),
                            const Divider(),
                            _buildInfoRow(
                                'Total Card Charge:', ' $totalCardCharge'),
                            const Divider(),
                            _buildInfoRow('Total Payable (6 USD):',
                                'XAF $totalPayable'),
                          ],
                        ),
                      ),
                    ),
                ],
              ],
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
        Text(value, style: const TextStyle(fontSize: 14)),
      ],
    );
  }
}
