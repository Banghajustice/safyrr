import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';
import 'package:safyrr/notifications/email_service.dart';

class BillPaymentScreen extends StatefulWidget {
  const BillPaymentScreen({super.key});

  @override
  State<BillPaymentScreen> createState() => _BillPaymentScreenState();
}

class _BillPaymentScreenState extends State<BillPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _contractController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  String? selectedPlatform;
  double userBalance = 0.0;
  bool isLoading = false;

  int feeXAF = 0;
  int totalXAF = 0;
  int netXAF = 0;

  static const int minAmountXAF = 3500; // Minimum XAF amount
  static const double feePercentage = 0.12; // 12%

  @override
  void initState() {
    super.initState();
    _getUserBalance();
    _amountController.addListener(_updateFeeAndTotal);
  }

  @override
  void dispose() {
    _amountController.removeListener(_updateFeeAndTotal);
    _amountController.dispose();
    _contractController.dispose();
    super.dispose();
  }

  void _updateFeeAndTotal() {
    final enteredAmountXAF = int.tryParse(_amountController.text.trim()) ?? 0;

    if (enteredAmountXAF < minAmountXAF) {
      setState(() {
        feeXAF = 0;
        totalXAF = 0;
        netXAF = 0;
      });
      return;
    }

    final fees = (enteredAmountXAF * feePercentage).round();
    final net = enteredAmountXAF - fees;

    setState(() {
      feeXAF = fees;
      totalXAF = enteredAmountXAF;
      netXAF = net;
    });
  }

  Future<void> _getUserBalance() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    setState(() {
      userBalance = (userDoc.data()?['balance'] ?? 0).toDouble();
    });
  }

  Future<void> _submitPayment() async {
    final enteredAmountXAF = int.tryParse(_amountController.text.trim()) ?? 0;

    if (!_formKey.currentState!.validate() || selectedPlatform == null) return;

    if (enteredAmountXAF < minAmountXAF) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Bill Payments start from $minAmountXAF XAF")),
      );
      return;
    }

    if (totalXAF > userBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Insufficient balance for this transaction.")),
      );
      return;
    }

    setState(() => isLoading = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final userData = userDoc.data();

    final userEmail = userData?['email'] ?? 'default@example.com';
    final userName = userData?['username'] ?? 'User';

    // Deduct XAF balance
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'balance': userBalance - totalXAF,
    });

    // Save payment info
    await FirebaseFirestore.instance.collection('bill_payments').add({
      'userId': uid,
      'platform': selectedPlatform,
      'contractNumber': _contractController.text.trim(),
      'amountXAF': enteredAmountXAF,
      'feeXAF': feeXAF,
      'netXAF': netXAF,
      'timestamp': DateTime.now(),
      'status': 'PENDING',
    });

    // Send Email Notification
    final emailService = EmailService(
      smtpServerName: 'smtp.mailersend.net',
      port: 587,
      username: 'MS_pvqqFv@test-eqvygm0n82zl0p7w.mlsender.net',
      password: 'mssp.DCTxaqd.0p7kx4xnww8g9yjr.m1xI5r2',
    );

    await emailService.sendEmail(
      toEmail: userEmail,
      subject: 'Your Bill Payment Has Been Submitted',
      body: '''
Hello $userName,

You have successfully submitted a bill payment on Prepaid Hub.

Details:
- Platform: $selectedPlatform
- Contract Number: ${_contractController.text.trim()}
- Amount: ${enteredAmountXAF.toStringAsFixed(0)} XAF
- Fee: ${feeXAF.toStringAsFixed(0)} XAF
- Net Sent: ${netXAF.toStringAsFixed(0)} XAF
- Status: PENDING

We will process your payment shortly.

Thank you for using safyrr!
''',
    );

    setState(() => isLoading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Bill payment submitted successfully.")),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const TransactionScreen()),
    );

    _contractController.clear();
    _amountController.clear();
    setState(() {
      selectedPlatform = null;
      feeXAF = 0;
      totalXAF = 0;
      netXAF = 0;
    });

    _getUserBalance();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Bill Payment")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Image.asset('assets/receipt.png', height: 150),
            const SizedBox(height: 20),

            Text("Balance: ${userBalance.toStringAsFixed(0)} XAF",
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Select Platform"),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _buildPlatformTile('ENEO', 'assets/eneo.png'),
                      const SizedBox(width: 16),
                      _buildPlatformTile('CAMWATER', 'assets/camwater.jpeg'),
                    ],
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _contractController,
                    decoration: const InputDecoration(
                      labelText: 'Contract Number',
                      hintText: 'Enter your contract number',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Please enter contract number' : null,
                  ),
                  const SizedBox(height: 16),

                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Amount (XAF)',
                      hintText: 'Enter amount in XAF',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || int.tryParse(value) == null ? 'Enter a valid amount' : null,
                  ),

                  const SizedBox(height: 8),
                  if ((int.tryParse(_amountController.text) ?? 0) < minAmountXAF &&
                      _amountController.text.isNotEmpty)
                    const Text(
                      "Bill Payments start from $minAmountXAF XAF",
                      style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
                    ),
                  if (totalXAF > 0)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Fee: $feeXAF XAF"),
                        Text("Net Sent: $netXAF XAF"),
                        Text(
                          "Total: $totalXAF XAF",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _submitPayment,
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Pay Bill"),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildPlatformTile(String name, String imagePath) {
    final isSelected = selectedPlatform == name;
    return GestureDetector(
      onTap: () => setState(() => selectedPlatform = name),
      child: Container(
        width: 130,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: isSelected ? Colors.blue : Colors.grey),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Image.asset(imagePath, height: 50),
            const SizedBox(height: 8),
            Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
