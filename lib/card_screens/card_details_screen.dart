import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:safyrr/card_screens/card_withraw_screen.dart';
import 'package:safyrr/card_screens/fund_card_screen.dart';
import 'package:safyrr/custom_card_widget.dart';
import 'package:safyrr/homepage.dart';

class CardDetailsScreen extends StatefulWidget {
  final String cardType;

  const CardDetailsScreen({super.key, required this.cardType});

  @override
  State<CardDetailsScreen> createState() => _CardDetailsScreenState();
}

class _CardDetailsScreenState extends State<CardDetailsScreen> {
  List<Map<String, dynamic>> userCards = [];
  String firstName = '';
  String lastName = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCards();
  }

  Future<void> _loadCards() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return;

      final uid = user.uid;
    final userEmail = user.email ?? '';

      final cardsSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('cards')
          .get();

            if (cardsSnapshot.docs.isEmpty) {
          setState(() {
            _isLoading = false;
          });
          return;
        }

     // 🔍 Fetch the first KYC document where the email field matches
    final kycSnapshot = await FirebaseFirestore.instance
        .collection("kyc_submissions")
        .where("email", isEqualTo: userEmail)
        .limit(1)
        .get();

     if (kycSnapshot.docs.isNotEmpty) {
      final kycData = kycSnapshot.docs.first.data();
      firstName = kycData['first_name'] ?? '';
      lastName = kycData['last_name'] ?? '';
    }


      List<Map<String, dynamic>> cards = [];

      for (var doc in cardsSnapshot.docs) {
        final data = doc.data();
        final cardId = data['card_id'] ?? '';
        final balance = await _fetchCardBalance(cardId);

        cards.add({
          'card_id': cardId,
          'masked_pan': _formatCardNumber(data['masked_pan'] ?? ''),
          'expiry_month': data['expiry_month'] ?? '',
          'expiry_year': data['expiry_year'] ?? '',
          'balance': balance,
          'card_type': data['brand'] ?? '',
        });
      }

      setState(() {
        userCards = cards;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading cards: $e");
    }
  }

  String _formatCardNumber(String cardNumber) {
    final clean = cardNumber.replaceAll(RegExp(r'\s+'), '');
    return clean.replaceAllMapped(RegExp(r".{1,4}"), (match) => "${match.group(0)} ").trim();
  }

  Future<double> _fetchCardBalance(String id) async {
    try {
      final uri = Uri.parse(
          'https://sandbox.rovicc.com/api/v1/cards/balance?card_id=$id');

      final response = await http.get(uri, headers: {
        'Authorization':
            'Bearer rv_sandbox_9ddf6ec5621f11f40768518602ddd4736ea9d4d01bf047ed',
      });

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);
        if (jsonData['status'] == 'success') {
          final data = jsonData['data'];
          return (data['available_balance_usd'] ?? 0).toDouble();
        }
      }
    } catch (e) {
      debugPrint("Balance fetch failed for card $id: $e");
    }

    return 0.0;
  }

  Widget buildActionButtons(Map<String, dynamic> card) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.credit_card, size: 18),
          label: const Text("Card Details"),
          onPressed: () {
            showDialog(
              context: context,
              builder: (_) => AlertDialog(
                title: const Text("Card Info"),
                content: Text(
                  "Card Number: ${card['masked_pan']}\n"
                  "Expiry: ${card['expiry_month']} / ${card['expiry_year']}",
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text("Close"),
                  ),
                ],
              ),
            );
          },
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.account_balance_wallet, size: 18),
          label: const Text("Fund Card"),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CardFundScreen()),
            );
          },
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.money_off, size: 18),
          label: const Text("Withdraw"),
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CardWithdrawScreen()),
            );
          },
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.block, size: 18),
          label: const Text("Deactivate"),
          onPressed: () {
            // Add deactivate logic
          },
        ),
      ],
    );
  }

  Widget buildBillingInfo() {
    const labelStyle = TextStyle(fontSize: 15, fontWeight: FontWeight.w500,fontFamily: 'TimesNewRoman',);
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('BILLING ADDRESS:',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        Text('Billing Address: 1007 N Orange st. 4th Floor', style: labelStyle),
        Text('Billing City: Wilmington', style: labelStyle),
        Text('Billing Country: United States', style: labelStyle),
        Text('Billing ZipCode: 19801', style: labelStyle),
        Text('Country Code: +1', style: labelStyle),
        Text('State: Delaware', style: labelStyle),
        SizedBox(height: 10),
         Text('Use This addresse for All International purchases when Required',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, fontFamily: 'TimesNewRoman',)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your Cards'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        actions: [
          IconButton(
            icon: const Icon(Icons.home),
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const HomePage()),
              );
            },
          ),
        ],
      ),
     body: _isLoading
    ? const Center(child: CircularProgressIndicator())
    : userCards.isEmpty
        ? const Center(child: Text("No cards found."))
        : SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Swipe through your cards",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  LayoutBuilder(
                      builder: (context, constraints) {
                        double maxWidth = constraints.maxWidth > 500
                            ? 500
                            : constraints.maxWidth;

                        return SizedBox(
                          height: 250, // Slightly taller to prevent overflow
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: userCards.map((card) {
                                return Padding(
                                  padding: const EdgeInsets.only(right: 12),
                                  child: SizedBox(
                                    width: maxWidth,
                                    child: CustomCardWidget(
                                      balance: "\$${card['balance'].toStringAsFixed(2)}",
                                      cardNumber: card['masked_pan'],
                                      expiry: "${card['expiry_month']} / ${card['expiry_year']}",
                                      cardType: card['card_type'],
                                      firstName: firstName,
                                      lastName: lastName,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 20),
                    const Text(
                      "Card Actions",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    buildActionButtons(userCards.first),
                    const SizedBox(height: 30),
                    buildBillingInfo(),
                ],
              ),
            ),
          ),


    );
  }
}
