import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';
import 'package:safyrr/notifications/email_service.dart';

class UsdtTransferScreen extends StatefulWidget {
  const UsdtTransferScreen({super.key});

  @override
  State<UsdtTransferScreen> createState() => _UsdtTransferScreenState();
}

class _UsdtTransferScreenState extends State<UsdtTransferScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _walletController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  String selectedNetwork = 'TRC20';
  double userBalance = 0.0; // Stored in XAF
  double feeXAF = 0.0;
  double totalAmountXAF = 0.0;
  bool isLoading = false;

  final double flatFeeXAF = 500.0; // flat fee
  final double minXAF = 3850.0; // equivalent to old $7 minimum

  @override
  void initState() {
    super.initState();
    fetchUserBalance();
    _amountController.addListener(_calculateFeeAndTotal);
  }

  @override
  void dispose() {
    _walletController.dispose();
    _amountController.removeListener(_calculateFeeAndTotal);
    _amountController.dispose();
    super.dispose();
  }

  Future<void> fetchUserBalance() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final doc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      setState(() {
        userBalance = double.tryParse(doc['balance'].toString()) ?? 0.0;
      });
    }
  }

  void _calculateFeeAndTotal() {
    final amountXAF = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (amountXAF < minXAF) {
      setState(() {
        feeXAF = 0.0;
        totalAmountXAF = 0.0;
      });
      return;
    }

    feeXAF = flatFeeXAF;
    totalAmountXAF = amountXAF + feeXAF;

    setState(() {});
  }

  Future<void> submitTransfer() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || !_formKey.currentState!.validate()) return;

    final wallet = _walletController.text.trim();
    final network = selectedNetwork;
    final amountXAF = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (amountXAF < minXAF) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Minimum transfer amount is XAF ${minXAF.toStringAsFixed(0)}'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    final totalXAF = amountXAF + flatFeeXAF;

    if (totalXAF > userBalance) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Insufficient balance.'),
        backgroundColor: Colors.red,
      ));
      return;
    }

    setState(() => isLoading = true);

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    final userData = userDoc.data();
    final userEmail = userData?['email'] ?? 'default@example.com';
    final userName = userData?['username'] ?? 'User';

    try {
      // Save transfer
      await FirebaseFirestore.instance.collection('usdt_transfers').add({
        'userId': user.uid,
        'walletAddress': wallet,
        'network': network,
        'amountXAF': amountXAF,
        'feeXAF': flatFeeXAF,
        'totalXAF': totalXAF,
        'timestamp': FieldValue.serverTimestamp(),
        'status': 'PENDING',
      });

      // Send email
      final emailService = EmailService(
        smtpServerName: 'smtp.mailersend.net',
        port: 587,
        username: 'MS_pvqqFv@test-eqvygm0n82zl0p7w.mlsender.net',
        password: 'mssp.DCTxaqd.0p7kx4xnww8g9yjr.m1xI5r2',
      );

      await emailService.sendEmail(
        toEmail: userEmail,
        subject: 'Your USDT Transfer Has Been Submitted',
        body: '''
Hello $userName,

You have successfully submitted a USDT transfer request on Prepaid Hub.

Details:
- Network: $network
- Wallet Address: $wallet
- Amount: XAF ${amountXAF.toStringAsFixed(0)}
- Fee: XAF ${flatFeeXAF.toStringAsFixed(0)}
- Total: XAF ${totalXAF.toStringAsFixed(0)}
- Status: PENDING

We will process your request shortly.

Thank you for using Prepaid Hub!
''',
      );

      // Deduct balance
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update({
        'balance': userBalance - totalXAF,
      });

      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('USDT Transfer Submitted Successfully.'),
        backgroundColor: Colors.green,
      ));

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const TransactionScreen()),
      );

      _walletController.clear();
      _amountController.clear();
      setState(() {
        selectedNetwork = 'TRC20';
        feeXAF = 0.0;
        totalAmountXAF = 0.0;
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Error: $e'),
        backgroundColor: Colors.red,
      ));
    } finally {
      setState(() => isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amountXAF = double.tryParse(_amountController.text) ?? 0.0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('USDT Transfer'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Image.asset('assets/wallet.png', height: 120),
            const SizedBox(height: 20),
            Text('Balance: XAF ${userBalance.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: _walletController,
                    decoration: const InputDecoration(
                      labelText: 'USDT Wallet Address',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Enter wallet address' : null,
                  ),
                  const SizedBox(height: 15),
                  DropdownButtonFormField<String>(
                    value: selectedNetwork,
                    items: ['TRC20', 'ERC20']
                        .map((network) =>
                            DropdownMenuItem(value: network, child: Text(network)))
                        .toList(),
                    onChanged: (value) {
                      if (value != null) setState(() => selectedNetwork = value);
                    },
                    decoration: const InputDecoration(
                      labelText: 'Select Network',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (XAF)',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty || double.tryParse(value) == null
                            ? 'Enter valid amount'
                            : null,
                  ),
                  const SizedBox(height: 10),
                  if (_amountController.text.isNotEmpty)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Fee: XAF ${flatFeeXAF.toStringAsFixed(0)}',
                          style: const TextStyle(color: Colors.grey),
                        ),
                        Text(
                          'Total: XAF ${totalAmountXAF.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: totalAmountXAF > userBalance
                                ? Colors.red
                                : Colors.black,
                          ),
                        ),
                      ],
                    ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : submitTransfer,
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text('Submit Transfer'),
                    ),
                  )
                ],
              ),
            )
          ],
        ),
      ),
    );
  }
}
