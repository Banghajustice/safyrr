import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mesomb/mesomb.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';

class PaymentScreen extends StatefulWidget {
  const PaymentScreen({super.key});

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _payerController = TextEditingController();
  final storage = const FlutterSecureStorage();

  String _selectedOperator = 'MTN';
  bool _isLoading = false;
  double _balance = 0;

  @override
  void initState() {
    super.initState();
    _loadUserBalance();
  }

  Future<void> _loadUserBalance() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    final bal = (userDoc.data()?['balance'] ?? 0).toDouble();
    setState(() {
      _balance = bal;
    });
  }

  Future<void> _makePayment() async {
  setState(() => _isLoading = true);

  final  xafAmount = double.tryParse(_amountController.text.trim());
  final payer = _payerController.text.trim();
  final double amount = ((xafAmount ?? 0)).round().toDouble();


  if (xafAmount == null || xafAmount <= 0 || payer.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Please enter a valid  amount and phone number.')),
    );
    setState(() => _isLoading = false);
    return;
  }

  // Helper: convert dynamic transaction object to Map<String, dynamic>
  Map<String, dynamic> txToMap(dynamic tx) {
    if (tx == null) return <String, dynamic>{};
    if (tx is Map) return Map<String, dynamic>.from(tx);

    // try toJson()
    try {
      final json = (tx as dynamic).toJson();
      if (json is Map<String, dynamic>) return Map<String, dynamic>.from(json);
    } catch (_) {}

    // fallback: dynamic field reads (best-effort)
    try {
      final dyn = tx as dynamic;
      final map = <String, dynamic>{
        'pk': dyn.pk ?? dyn.reference ?? dyn.id,
        'reference': dyn.reference ?? dyn.operatorReference ?? dyn.operator_reference,
        'status': dyn.status,
        'type': dyn.type,
        'amount': dyn.amount,
        'fees': dyn.fees,
        'service': dyn.service,
        'operator_reference': dyn.operatorReference ?? dyn.operator_reference,
        'message': dyn.message,
        'ts': dyn.ts ?? dyn.timestamp,
        'country': dyn.country,
        'currency': dyn.currency,
        'code': dyn.code,
        'b_party': dyn.bParty ?? dyn.b_party,
        'direction': dyn.direction,
      }..removeWhere((k, v) => v == null);
      return map;
    } catch (_) {
      return <String, dynamic>{};
    }
  }

  try {
    // <-- Replace with your real Mesomb keys
    const applicationKey = '0250206d242cea9cadf4d442dcbd1086802bbd23 ';
    const accessKey = '617e78af-800b-467a-8f4f-1b0344fb546c';
    const secretKey = 'e6f2710c-18ad-41e1-91d1-92c8c3c51a43';

    final client = PaymentOperation(applicationKey, accessKey, secretKey);

    // call makeCollect with named parameters (this is the required style)
    final dynamic response = await client.makeCollect(
      payer: payer,
      amount: amount,
      service: _selectedOperator, // "MTN" or "ORANGE"
      country: 'CM',
      currency: 'XAF',
    );

    // Determine whether the SDK reports immediate success
    bool opSuccess = false;
    bool txSuccess = false;
    try {
      opSuccess = (response as dynamic).isOperationSuccess() == true;
    } catch (_) {
      if (response is Map) opSuccess = (response['success'] == true);
    }
    try {
      txSuccess = (response as dynamic).isTransactionSuccess() == true;
    } catch (_) {
      if (response is Map) {
        final txFallback = response['transaction'];
        if (txFallback is Map && (txFallback['status'] ?? '').toString().toUpperCase().contains('SUCCESS')) {
          txSuccess = true;
        }
      }
    }

    // Extract transaction object (SDK sometimes wraps it)
    dynamic txObj;
    if (response is Map && response['transaction'] != null) {
      txObj = response['transaction'];
    } else {
      try {
        txObj = (response as dynamic).transaction;
      } catch (_) {
        txObj = response;
      }
    }

    final Map<String, dynamic> txMap = txToMap(txObj);

    final String? pk = (txMap['pk'] ?? txMap['reference'] ?? txMap['id'])?.toString();
    if (pk == null || pk.isEmpty) {
      await storage.write(key: 'mesomb_transaction_pk', value: '');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment initiated but no transaction id (pk) returned.')),
      );
      setState(() => _isLoading = false);
      return;
    }

    // persist pk
    await storage.write(key: 'mesomb_transaction_pk', value: pk);

    // Determine amounts (use returned amount if present; else requested)
    double paidXaf = 0.0;
    if (txMap['amount'] is num) {
      paidXaf = (txMap['amount'] as num).toDouble();
    } else {
      paidXaf = amount.toDouble();
    }

    // Firestore refs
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

    // Save initial transaction doc (merge returned txMap + your fields)
    final Map<String, dynamic> docData = {
      ...txMap,
      'pk': pk,
      'Operator_reference': txMap['reference'] ?? pk,
      'amount_xaf': paidXaf,
      'currency': 'XAF', // kept as your previous structure
      'status': txMap['status'] ?? (txSuccess ? 'SUCCESS' : 'PENDING'),
      'operator': txMap['service'] ?? _selectedOperator,
      'timestamp': FieldValue.serverTimestamp(),
      'userId': userId,
      'payer': payer,
      'type': 'deposit',
    }..removeWhere((k, v) => v == null);

    await txDocRef.set(docData, SetOptions(merge: true));

    // If SDK already says success -> update balance immediately and finish
    if (txSuccess) {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final snapshot = await tx.get(userRef);
        final currentBalance = (snapshot.data()?['balance'] ?? 0).toDouble();
        final newBalance = currentBalance + paidXaf;
        tx.update(userRef, {'balance': newBalance});
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment successful!')));
      _amountController.clear();
      _payerController.clear();
      _loadUserBalance();
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const TransactionScreen()));
      setState(() => _isLoading = false);
      return;
    }

    // Otherwise poll getTransactions([pk]) until success or timeout
    const int maxRetries = 6;
    int attempts = 0;
    bool paymentSuccessful = false;

    while (!paymentSuccessful && attempts < maxRetries) {
      attempts++;
      await Future.delayed(const Duration(seconds: 5));

      try {
        final dynamic txsResponse = await client.getTransactions([pk]);
        // normalize txsResponse to List<dynamic>
        List<dynamic> txList = <dynamic>[];
        if (txsResponse is List) {
          txList = txsResponse;
        } else if (txsResponse is Map && txsResponse['transactions'] is List) {
          txList = txsResponse['transactions'];
        } else if (txsResponse is Map) {
          txList = [txsResponse];
        }

        if (txList.isNotEmpty) {
          final Map<String, dynamic> updatedMap = txToMap(txList.first);
          final String statusStr = (updatedMap['status'] ?? '').toString().toUpperCase();

          // update Firestore with latest info
          await txDocRef.set({
            ...updatedMap,
             'pk': pk,
            'amount_xaf': updatedMap['amount'] ?? paidXaf,
            'status': statusStr,
            'operator': updatedMap['service'] ?? _selectedOperator,
            'operator_reference': updatedMap['reference'] ?? updatedMap['reference'],
            'timestamp': FieldValue.serverTimestamp(),
            'userId': userId,
            'payer': payer,
            'type': 'deposit',
          }, SetOptions(merge: true));

          if (statusStr.contains('SUCCESS')) {
            paymentSuccessful = true;

            // update balance once on success
            await FirebaseFirestore.instance.runTransaction((tx) async {
              final snapshot = await tx.get(userRef);
              final currentBalance = (snapshot.data()?['balance'] ?? 0).toDouble();
              final newBalance = currentBalance + paidXaf;
              tx.update(userRef, {'balance': newBalance});
            });

            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payment successful!')));
            _amountController.clear();
            _payerController.clear();
            _loadUserBalance();
            Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const TransactionScreen()));
            break;
          } else {
            Get.snackbar('Attempt $attempts', 'Payment not completed yet. Status: $statusStr');
          }
        } else {
          Get.snackbar('Attempt $attempts', 'No transaction info returned yet.');
        }
      } catch (e) {
        Get.snackbar('Check error', 'Error while checking transaction: $e');
      }
    }

    if (!paymentSuccessful) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Payment pending / timed out. Check transactions later.')),
      );
    }
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Error during payment: $e")),
    );
  } finally {
    setState(() => _isLoading = false);
  }
}


  @override
  void dispose() {
    _amountController.dispose();
    _payerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deposit')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Center(
              child: Image.asset('assets/mobile-pay.png', height: 120),
            ),
            const SizedBox(height: 20),

            /// ✅ Show Balance
            Text(
              'Current Balance: XAF ${_balance.toStringAsFixed(2)}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),

            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Amount (XAF)'),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _payerController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Phone number (e.g. 670000000)',
              ),
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField<String>(
              value: _selectedOperator,
              decoration: const InputDecoration(labelText: 'Select Operator'),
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
                    icon: const Icon(Icons.payment),
                    label: const Text('Pay Now'),
                    onPressed: _makePayment,
                  ),
          ],
        ),
      ),
    );
  }
}
