import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CardFundScreen extends StatefulWidget {
  const CardFundScreen({super.key});

  @override
  State<CardFundScreen> createState() => _CardFundScreenState();
}

class _CardFundScreenState extends State<CardFundScreen> with SingleTickerProviderStateMixin {
  double _userBalance = 0;
  double _amount = 0;
  double _totalCharge = 1.00;
  bool _isLoading = false;

  final _amountController = TextEditingController();

  // New vars
   List<Map<String, dynamic>> _userCards = [];// masked_pan -> card_id
  String? _selectedMaskedPan;
  String? _selectedCardId;

  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _fetchUserBalance();
    _loadUserCards();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _animation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  Future<void> _loadUserCards() async {
  final uid = FirebaseAuth.instance.currentUser?.uid;
  if (uid == null) return;

  final snapshot = await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('cards')
      .get();

  final List<Map<String, dynamic>> cards = snapshot.docs.map((doc) {
    final data = doc.data();
    return {
      'card_id': data['card_id'] ?? doc.id,
      'masked_pan': data['masked_pan'] ?? '**** **** ****',
    };
  }).toList();

  setState(() {
    _userCards = cards;
    if (cards.isNotEmpty) {
      _selectedCardId = cards.first['card_id'];
      _selectedMaskedPan = cards.first['masked_pan'];
    }
  });
}


  Future<void> _fetchUserBalance() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      final snapshot = await FirebaseFirestore.instance.collection('users').doc(userId).get();
      final balance = (snapshot.data()?['balance'] ?? 0).toDouble();
      setState(() {
        _userBalance = balance;
      });
    }
  }

  void _calculateTotalCharge(String input) {
    final enteredAmount = double.tryParse(input) ?? 0.0;
    setState(() {
      _amount = enteredAmount;
      _totalCharge = _amount + 1.00; // $1 fee
    });
  }

  Future<void> _fundCard() async {
  if (_selectedCardId == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Please select a card to fund.")),
    );
    return;
  }

  if (_amount <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Enter a valid amount.")),
    );
    return;
  }

  setState(() => _isLoading = true);

  try {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userRef = FirebaseFirestore.instance.collection('users').doc(uid);

    // 🔹 Step 1: Check balance inside transaction
    double currentBalance = 0.0;
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) throw Exception("User not found");

      currentBalance = (snapshot['balance'] ?? 0.0).toDouble();
      if (_totalCharge > currentBalance) {
        throw Exception("Insufficient balance to fund card (including fees).");
      }
    });

    // 🔹 Step 2: Call API (outside transaction)
    final response = await http.post(
      Uri.parse("https://sandbox.rovicc.com/api/v1/cards/fund"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer rv_sandbox_9ddf6ec5621f11f40768518602ddd4736ea9d4d01bf047ed",
      },
      body: jsonEncode({
        "card_id": _selectedCardId,
        "amount_usd": _amount,
      }),
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body);
      throw Exception("Card funding failed: ${error['message'] ?? 'Unknown error'}");
    }

    // 🔹 Step 3: Deduct balance transactionally
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(userRef);
      if (!snapshot.exists) throw Exception("User not found");

      final latestBalance = (snapshot['balance'] ?? 0.0).toDouble();
      if (_totalCharge > latestBalance) {
        throw Exception("Balance changed during process. Try again.");
      }

      transaction.update(userRef, {
        "balance": latestBalance - _totalCharge,
      });
    });

    // ✅ Success
    Fluttertoast.showToast(
      msg: 'Card funded successfully.',
      backgroundColor: Colors.green,
    );
    _amountController.clear();
    _calculateTotalCharge('0');
    _fetchUserBalance();
  } catch (e) {
    Fluttertoast.showToast(
      msg: e.toString(),
      backgroundColor: Colors.red,
    );
  } finally {
    setState(() => _isLoading = false);
  }
}



  @override
  void dispose() {
    _amountController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCardSelected = _selectedCardId != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Fund Virtual Card"),
        centerTitle: true,
        backgroundColor: Colors.blue,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Your Main Balance: \$${_userBalance.toStringAsFixed(2)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green),
            ),
            const SizedBox(height: 20),
/// 🔽 Dropdown for selecting card
          if (_userCards.isNotEmpty)
            DropdownButtonFormField<String>(
              value: _selectedCardId,
              items: _userCards.map((card) {
                return DropdownMenuItem<String>(
                  value: card['card_id'], // Use unique ID as value
                  child: Text(card['masked_pan'] ?? '**** ****'), // Show masked_pan
                );
              }).toList(),
              onChanged: (selectedCardId) {
                final selectedCard = _userCards.firstWhere(
                    (card) => card['card_id'] == selectedCardId);
                setState(() {
                  _selectedCardId = selectedCardId;
                  _selectedMaskedPan = selectedCard['masked_pan'];
                });
              },
              decoration: const InputDecoration(
                labelText: 'Select Card',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: "Amount in USD",
                hintText: "Enter amount to fund",
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                prefixIcon: const Icon(Icons.attach_money),
              ),
              onChanged: _calculateTotalCharge,
            ),

            const SizedBox(height: 20),

            Text(
              "Total Charge (Including \$1 Fee): \$${_totalCharge.toStringAsFixed(2)}",
              style: const TextStyle(fontSize: 16, color: Colors.orange),
            ),
            const Spacer(),

            ScaleTransition(
              scale: _animation,
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.credit_card, color: Colors.white),
                  label: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Load Card", style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isLoading || !isCardSelected
                      ? null
                      : () {
                          _animationController.forward().then((_) {
                            _animationController.reverse();
                          });
                          _fundCard();
                        },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
