import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mesomb/mesomb.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';

class WithdrawalScreen extends StatefulWidget {
  const WithdrawalScreen({super.key});

  @override
  State<WithdrawalScreen> createState() => _WithdrawalScreenState();
}

class _WithdrawalScreenState extends State<WithdrawalScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _receiverController = TextEditingController();
  final storage = const FlutterSecureStorage();

  String _selectedOperator = 'MTN';
  bool _isLoading = false;
  double _userBalance = 0;
  double _calculatedFees = 0;
  double _netAmount = 0;

  @override
  void initState() {
    super.initState();
    _fetchUserBalance();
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

  void _calculateFees(String value) {
    final amount = double.tryParse(value.trim());
    if (amount != null) {
      // Calculate 12% fee, round it to whole number
      final fees = (amount * 0.12).round().toDouble(); // rounding to nearest integer
      final net = (amount - fees).round().toDouble();  // ensure net is also a whole number
      setState(() {
        _calculatedFees = fees.round().toDouble();
        _netAmount = net.round().toDouble();
      });
    } else {
      setState(() {
        _calculatedFees = 0;
        _netAmount = 0;
      });
    }
  }

 Future<void> _makeWithdrawal() async {
  setState(() => _isLoading = true);

  final xafAmount = double.tryParse(_amountController.text.trim());
  final receiver = _receiverController.text.trim();
 

  if (xafAmount == null || xafAmount <= 0 || receiver.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Enter valid USD amount and phone number.')),
    );
    setState(() => _isLoading = false);
    return;
  }

  if (xafAmount > _userBalance) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Insufficient  balance.')),
    );
    setState(() => _isLoading = false);
    return;
  }

  try {
    const applicationKey = '0250206d242cea9cadf4d442dcbd1086802bbd23';
    const accessKey = '617e78af-800b-467a-8f4f-1b0344fb546c';
    const secretKey = 'e6f2710c-18ad-41e1-91d1-92c8c3c51a43';

    final client = PaymentOperation(applicationKey, accessKey, secretKey);

    // Make withdrawal (like makeDeposit for PaymentScreen)
    final dynamic response = await client.makeDeposit(
      receiver: receiver,
      amount: _netAmount,
      service: _selectedOperator,
      country: 'CM',
      currency: 'XAF',
    );

    // Helper to normalize transaction
    Map<String, dynamic> txToMap(dynamic tx) {
      if (tx == null) return <String, dynamic>{};
      if (tx is Map) return Map<String, dynamic>.from(tx);
      try { return Map<String, dynamic>.from((tx as dynamic).toJson()); } catch (_) {}
      try {
        final dyn = tx as dynamic;
        return {
          'pk': dyn.pk ?? dyn.reference ?? dyn.id,
          'reference': dyn.reference ?? dyn.operatorReference ?? dyn.operator_reference,
          'status': dyn.status,
          'amount': dyn.amount,
          'service': dyn.service,
          'operator_reference': dyn.operatorReference ?? dyn.operator_reference,
        }..removeWhere((k, v) => v == null);
      } catch (_) { return <String, dynamic>{}; }
    }

    final Map<String, dynamic> txMap = txToMap(
      response is Map && response['transaction'] != null ? response['transaction'] : response
    );

    final String? pk = (txMap['pk'] ?? txMap['reference'] ?? txMap['id'])?.toString();
    if (pk == null || pk.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Withdrawal initiated but no transaction ID returned.')),
      );
      setState(() => _isLoading = false);
      return;
    }

    await storage.write(key: 'withdrawal_transaction_pk', value: pk);

    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in.')),
      );
      setState(() => _isLoading = false);
      return;
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(userId);
    final txDocRef = userRef.collection('transactions').doc(pk);

    // Save initial transaction doc
  
    final double paidXaf = xafAmount;
    await txDocRef.set({
  ...txMap,
  'pk': pk,
  'Operator_reference': txMap['reference'] ?? pk,
  'amount_xaf': paidXaf,
  'currency': 'XAF',
  'status': txMap['status'] ?? 'PENDING',
  'operator': txMap['service'] ?? _selectedOperator,
  'timestamp': FieldValue.serverTimestamp(),
  'userId': userId,
  'receiver': receiver,
  'type': 'withdrawal',
}, SetOptions(merge: true));

    // Poll getTransactions([pk]) until success
    const int maxRetries = 6;
    int attempts = 0;
    bool withdrawalSuccessful = false;

    while (!withdrawalSuccessful && attempts < maxRetries) {
      attempts++;
      await Future.delayed(const Duration(seconds: 5));

      try {
        final dynamic txsResponse = await client.getTransactions([pk]);
        List<dynamic> txList = [];
        if (txsResponse is List) {
          txList = txsResponse;
        // ignore: curly_braces_in_flow_control_structures
        } else if (txsResponse is Map && txsResponse['transactions'] is List) txList = txsResponse['transactions'];
        // ignore: curly_braces_in_flow_control_structures
        else if (txsResponse is Map) txList = [txsResponse];

        if (txList.isNotEmpty) {
          final Map<String, dynamic> updatedMap = txToMap(txList.first);
          final String statusStr = (updatedMap['status'] ?? '').toString().toUpperCase();

         await txDocRef.set({
        ...txMap,
        'pk': pk,
        'Operator_reference': txMap['reference'] ?? pk,
        'amount_xaf': paidXaf,
        'currency': 'XAF',
        'status': txMap['status'] ?? 'PENDING',
        'operator': txMap['service'] ?? _selectedOperator,
        'timestamp': FieldValue.serverTimestamp(),
        'userId': userId,
        'receiver': receiver,
        'type': 'withdrawal',
      }, SetOptions(merge: true));

          if (statusStr.contains('SUCCESS')) {
            withdrawalSuccessful = true;

            // Deduct user balance
            await FirebaseFirestore.instance.runTransaction((tx) async {
              final snapshot = await tx.get(userRef);
              final currentBalance = (snapshot.data()?['balance'] ?? 0).toDouble();
              tx.update(userRef, {'balance': currentBalance - paidXaf});
            });

            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Withdrawal successful!')));
            _amountController.clear();
            _receiverController.clear();
            _fetchUserBalance();
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const TransactionScreen()),
            );
            break;
          } else {
            Get.snackbar('Attempt $attempts', 'Withdrawal not completed yet. Status: $statusStr');
          }
        } else {
          Get.snackbar('Attempt $attempts', 'No transaction info yet.');
        }
      } catch (e) {
        Get.snackbar('Check error', 'Error while checking transaction: $e');
      }
    }

    if (!withdrawalSuccessful) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Withdrawal pending / timed out.')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error during withdrawal: $e")),
    );
  } finally {
    setState(() => _isLoading = false);
  }
}

  @override
  void dispose() {
    _amountController.dispose();
    _receiverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Withdraw')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Image.asset(
                'assets/mobile-withraw.png',
                height: 100,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              "Balance: ${_userBalance.toStringAsFixed(2)} XAF",
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (XAF)'),
              onChanged: _calculateFees,
            ),
            const SizedBox(height: 10),
            Text(" Fee: $_calculatedFees XAF"),
            Text("Net amount to send: $_netAmount XAF"),
            const SizedBox(height: 10),
            TextField(
              controller: _receiverController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number (e.g. 670000000)',
              ),
            ),
            const SizedBox(height: 10),
            DropdownButton<String>(
              value: _selectedOperator,
              items: ['MTN', 'ORANGE'].map((String value) {
                return DropdownMenuItem(value: value, child: Text(value));
              }).toList(),
              onChanged: (String? newValue) {
                setState(() {
                  _selectedOperator = newValue!;
                });
              },
            ),
            const SizedBox(height: 30),
            _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ElevatedButton.icon(
                    icon: const Icon(Icons.send),
                    label: const Text('Withdraw Now'),
                    onPressed: _makeWithdrawal,
                  ),
          ],
        ),
      ),
    );
  }
}
