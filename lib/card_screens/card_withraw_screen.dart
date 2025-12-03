import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class CardWithdrawScreen extends StatefulWidget {
  const CardWithdrawScreen({super.key});

  @override
  State<CardWithdrawScreen> createState() => _CardWithdrawScreenState();
}

class _CardWithdrawScreenState extends State<CardWithdrawScreen>
    with SingleTickerProviderStateMixin {
  final _amountController = TextEditingController();
  double _userBalance = 0;
  bool _isLoading = false;

  List<Map<String, dynamic>> _userCards = [];
  String? _selectedCardId;
  String? _selectedMaskedPan;

  late AnimationController _animationController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _fetchUserBalance();
    _loadUserCards();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
      lowerBound: 0.95,
      upperBound: 1.0,
    );

    _animation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    );
  }

  Future<void> _fetchUserBalance() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId != null) {
      final snapshot =
          await FirebaseFirestore.instance.collection('users').doc(userId).get();
      final balance = (snapshot.data()?['balance'] ?? 0).toDouble();
      setState(() {
        _userBalance = balance;
      });
    }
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

  Future<void> _withdrawFromCard() async {
  final amountText = _amountController.text.trim();
  final amount = double.tryParse(amountText);

  if (amount == null || amount <= 0 || _selectedCardId == null) {
    Fluttertoast.showToast(
      msg: 'Please enter a valid amount.',
      backgroundColor: Colors.red,
    );
    return;
  }

  setState(() => _isLoading = true);

  try {
    // ✅ Step 1: Get real-time card balance from API
    final cardBalance = await _fetchCardBalance(_selectedCardId!);
    if (amount > cardBalance) {
      Fluttertoast.showToast(
        msg: 'Insufficient card balance.',
        backgroundColor: Colors.red,
      );
      setState(() => _isLoading = false);
      return;
    }

    // ✅ Step 2: Prepare Firestore transaction (but do not commit yet)
    final userDoc = FirebaseFirestore.instance
        .collection('users')
        .doc(FirebaseAuth.instance.currentUser!.uid);

    // We'll store this for later to ensure atomic update
    double? currentBalance;

    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(userDoc);
      if (!snapshot.exists) throw Exception('User record not found');

      currentBalance = (snapshot['balance'] ?? 0).toDouble();
      // No update here yet — just fetching so we can use it after API success
    });

    // ✅ Step 3: Call withdrawal API
    final url = Uri.parse('https://sandbox.rovicc.com/api/v1/cards/withdraw');
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer rv_sandbox_9ddf6ec5621f11f40768518602ddd4736ea9d4d01bf047ed',
    };
    final body = jsonEncode({
      'card_id': _selectedCardId,
      'amount_usd': amount,
    });

    final apiResponse = await http.post(url, headers: headers, body: body);

    if (apiResponse.statusCode != 200) {
      Fluttertoast.showToast(
        msg: 'Card withdrawal failed: ${apiResponse.body}',
        backgroundColor: Colors.red,
      );
      setState(() => _isLoading = false);
      return;
    }

    // ✅ Step 4: Commit Firestore update transactionally
    await FirebaseFirestore.instance.runTransaction((transaction) async {
      final snapshot = await transaction.get(userDoc);
      if (!snapshot.exists) throw Exception('User record not found');

      // This double-check ensures no changes happened between API call and now
      final latestBalance = (snapshot['balance'] ?? 0).toDouble();
      if (latestBalance != currentBalance) {
        throw Exception('Balance changed, please try again.');
      }

      transaction.update(userDoc, {
        'balance': latestBalance + amount,
      });
    });

    Fluttertoast.showToast(
      msg: 'Card withdrawal successful.',
      backgroundColor: Colors.green,
    );

    _amountController.clear();
    _fetchUserBalance(); // Refresh UI

  } catch (e) {
    Fluttertoast.showToast(
      msg: 'Error: $e',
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
    final netAmount = double.tryParse(_amountController.text.trim()) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Withdraw from Card"),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              "Main Account Balance: \$${_userBalance.toStringAsFixed(2)}",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                labelText: "Amount to withdraw (USD)",
                border: OutlineInputBorder(),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 20),
            ScaleTransition(
              scale: _animation,
              child: SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.download, color: Colors.white),
                  label: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Withdraw", style: TextStyle(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isLoading || _selectedCardId == null
                      ? null
                      : () {
                          _animationController.forward().then((_) {
                            _animationController.reverse();
                          });
                          _withdrawFromCard();
                        },
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (netAmount > 0)
              Text(
                "Net Withdraw: \$${netAmount.toStringAsFixed(2)}",
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
          ],
        ),
      ),
    );
  }
}
