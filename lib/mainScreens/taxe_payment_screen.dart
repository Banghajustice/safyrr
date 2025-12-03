import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';
import 'package:safyrr/notifications/email_service.dart';

class TaxePaymentScreen extends StatefulWidget {
  const TaxePaymentScreen({super.key});

  @override
  State<TaxePaymentScreen> createState() => _TaxePaymentScreenState();
}

class _TaxePaymentScreenState extends State<TaxePaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _contractController = TextEditingController();
  final TextEditingController _amountController = TextEditingController();

  String? selectedPlatform;
  double userBalance = 0.0;
  double feeXaf = 0.0;
  double totalXaf = 0.0;
  bool isLoading = false;

  static const double minXafAmount = 3500.0; // ≈ $7
  static const double feePercentage = 0.05; // 5%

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

  Future<void> _getUserBalance() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    setState(() {
      userBalance = (userDoc.data()?['balance'] ?? 0).toDouble();
    });
  }

  void _updateFeeAndTotal() {
    final xafAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (xafAmount < minXafAmount) {
      setState(() {
        feeXaf = 0.0;
        totalXaf = 0.0;
      });
      return;
    }

    final calculatedFee = xafAmount * feePercentage;
    final calculatedTotal = xafAmount + calculatedFee;

    setState(() {
      feeXaf = calculatedFee;
      totalXaf = calculatedTotal;
    });
  }

  Future<void> _submitPayment() async {
    final xafAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (!_formKey.currentState!.validate() || selectedPlatform == null) return;

    if (xafAmount < minXafAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Tax Payments start from 3500 XAF")),
      );
      return;
    }

    if (totalXaf > userBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Insufficient balance for this transaction."),
        ),
      );
      return;
    }

    setState(() => isLoading = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final userData = userDoc.data();

    final userEmail = userData?['email'] ?? 'default@example.com';
    final userName = userData?['username'] ?? 'User';

    // Deduct XAF balance
    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'balance': userBalance - totalXaf,
    });

    // Save payment info (XAF only)
    await FirebaseFirestore.instance.collection('taxe_payments').add({
      'userId': uid,
      'platform': selectedPlatform,
      'billId': _contractController.text.trim(),
      'amountXaf': xafAmount,
      'feeXaf': feeXaf,
      'totalXaf': totalXaf,
      'timestamp': DateTime.now(),
      'status': 'PENDING',
    });

    // Send Email
    final emailService = EmailService(
      smtpServerName: 'smtp.mailersend.net',
      port: 587,
      username: 'MS_pvqqFv@test-eqvygm0n82zl0p7w.mlsender.net',
      password: 'mssp.DCTxaqd.0p7kx4xnww8g9yjr.m1xI5r2',
    );

    await emailService.sendEmail(
      toEmail: userEmail,
      subject: 'Your Tax Payment Has Been Submitted',
      body: '''
Hello $userName,

You have successfully submitted a tax payment on Prepaid Hub.

Details:
- Platform: $selectedPlatform
- Bill ID: ${_contractController.text.trim()}
- Amount: ${xafAmount.toStringAsFixed(0)} XAF
- Fee: ${feeXaf.toStringAsFixed(0)} XAF
- Total: ${totalXaf.toStringAsFixed(0)} XAF
- Status: PENDING

We will process your payment shortly.

Thank you for using safyrr!
''',
    );

    setState(() {
      isLoading = false;
      feeXaf = 0.0;
      totalXaf = 0.0;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Tax payment submitted successfully.")),
    );

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const TransactionScreen()),
    );

    _contractController.clear();
    _amountController.clear();
    setState(() => selectedPlatform = null);
    _getUserBalance();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Taxes Payment")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Image.asset('assets/taxes.png', height: 150),
            const SizedBox(height: 20),
            Text(
              "Balance: ${userBalance.toStringAsFixed(0)} XAF",
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Select Service"),
                  Row(
                    children: [
                      _buildPlatformTile('DOUANES', 'assets/douane.png'),
                      const SizedBox(width: 16),
                      _buildPlatformTile('DGI', 'assets/DGI.png'),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _contractController,
                    decoration: const InputDecoration(
                      labelText: 'Bill ID',
                      hintText: 'Enter your Bill ID',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) =>
                        value == null || value.isEmpty ? 'Please enter Bill ID' : null,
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
                        value == null || double.tryParse(value) == null
                            ? 'Enter a valid XAF amount'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  if (_amountController.text.isNotEmpty) xafAmountDisplay(),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _submitPayment,
                      child: isLoading
                          ? const CircularProgressIndicator(color: Colors.white)
                          : const Text("Pay Tax"),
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

  Widget xafAmountDisplay() {
    final xafAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;

    if (xafAmount < minXafAmount) {
      return const Text(
        "Tax Payments start from 3500 XAF",
        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Fee: ${feeXaf.toStringAsFixed(0)} XAF",
          style: const TextStyle(fontSize: 16, color: Colors.black54),
        ),
        const SizedBox(height: 4),
        Text(
          "Total: ${totalXaf.toStringAsFixed(0)} XAF",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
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
