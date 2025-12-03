import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:safyrr/mainScreens/main_transaction.dart';
import 'package:safyrr/notifications/email_service.dart';

class TvBundleScreen extends StatefulWidget {
  const TvBundleScreen({super.key});

  @override
  State<TvBundleScreen> createState() => _TvBundleScreenState();
}

class _TvBundleScreenState extends State<TvBundleScreen> {
  String? selectedProvider;
  String? selectedProduct;
  double? selectedAmount; // Amount in XAF
  double userBalance = 0.0; // Stored in XAF
  final TextEditingController _subscriptionNumberController = TextEditingController();

  // Flat fee in XAF
  final double flatFeeXaf = 500.0;

  final Map<String, String> providers = {
    'Canal+': 'assets/canal+.png',
    'Startimes': 'assets/startimes.jpeg',
    'DSTV': 'assets/DSTV.png',
  };

  final Map<String, List<Map<String, dynamic>>> products = {
    'Canal+': [
      {'label': 'XAF 5,000 - ACCESS 1-MOIS', 'amount': 5000.0},
      {'label': 'XAF 10,000 - EVASION 1-MOIS', 'amount': 10000.0},
      {'label': 'XAF 10,000 - ACCESS (ENG 1Month)', 'amount': 10000.0},
      {'label': 'XAF 12,000 - ACCESS + CHARME', 'amount': 12000.0},
      {'label': 'XAF 15,000 - ACCESS + 1Mois', 'amount': 15000.0},
      {'label': 'XAF 15,000 - EVASION ( ENG 1Month)', 'amount': 15000.0},
      {'label': 'XAF 17,000 - ACCESS+ (ENG 1Month)', 'amount': 17000.0},
      {'label': 'XAF 22,500 - EVASION + 1MONTH', 'amount': 22500.0},
      {'label': 'XAF 24,500 - EVASION+ (ENG 1Month)', 'amount': 24500.0},
      {'label': 'XAF 30,000 - ACCESS 6-MOIS', 'amount': 30000.0},
      {'label': 'XAF 30,000 - EVASION 3-MOIS', 'amount': 30000.0},
      {'label': 'XAF 45,000 - TOUTE CANAL+ 1MOIS', 'amount': 45000.0},
      {'label': 'XAF 47,000 - TOUTE CANAL+ (ENG 1Month)', 'amount': 47000.0},
      {'label': 'XAF 60,000 - EVASION 6-MOIS', 'amount': 60000.0},
      {'label': 'XAF 67,500 - EVASION + 3 MOIS', 'amount': 67500.0},
      {'label': 'XAF 135,000 - EVASION + 6-MOIS', 'amount': 135000.0},
      {'label': 'XAF 135,000 - TOUTE CANAL+ 3 MOIS', 'amount': 135000.0},
      {'label': 'XAF 270,000 - TOUTE CANAL+ 6 MOIS', 'amount': 270000.0},
    ],
    'Startimes': [
      {'label': 'XAF 5,000 - STARTIMES SMART', 'amount': 5000.0},
      {'label': 'XAF 9,000 - SMARTIMES SUPER EN', 'amount': 9000.0},
      {'label': 'XAF 9,000 - STARTIMES SUPER FR', 'amount': 9000.0},
      {'label': 'XAF 10,500 - STARTIMES MAX', 'amount': 10500.0},
      {'label': 'XAF 13,500 - STARTIMES CHINIOS', 'amount': 13500.0},
    ],
    'DSTV': [
      {'label': 'XAF 3,500 - DSTV PADI 1 MOIS', 'amount': 3500.0},
      {'label': 'XAF 6,500 - DSTV YANGA 1 MOIS', 'amount': 6500.0},
      {'label': 'XAF 9,500 - DSTV CONFAM 01 MOIS', 'amount': 9500.0},
      {'label': 'XAF 13,000 - DSTV COMPACT 01 MOIS', 'amount': 13000.0},
      {'label': 'XAF 14,500 - DSTV CONFAM + SHOWMAX 01 MOIS', 'amount': 14500.0},
      {'label': 'XAF 19,500 - DSTV COMPACT PLUS 01 MOIS', 'amount': 19500.0},
      {'label': 'XAF 24,500 - DSTV COMPACT + SHOWMAX 01 MOIS', 'amount': 24500.0},
      {'label': 'XAF 28,000 - DSTV PREMUIM 01 MOIS', 'amount': 28000.0},
      {'label': 'XAF 35,000 - DSTV COMPACT PLUS + SHOWMAX 01 MOIS', 'amount': 35000.0},
      {'label': 'XAF 45,000 - DSTV PREMIUM W/Afr E36 + SHOWMAX 01 MOIS', 'amount': 45000.0},
      {'label': 'XAF 55,000 - DSTV PREMUIM ASIA 01 MOIS', 'amount': 55000.0},
    ],
  };

  @override
  void initState() {
    super.initState();
    fetchUserBalance();
  }

  Future<void> fetchUserBalance() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    setState(() {
      userBalance = doc['balance']?.toDouble() ?? 0.0; // Balance stored in XAF
    });
  }

  void handleSubmit() async {
    if (selectedProvider == null || selectedProduct == null || _subscriptionNumberController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please complete all fields')));
      return;
    }

    final double totalXaf = selectedAmount! + flatFeeXaf;

    if (userBalance < totalXaf) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Insufficient balance')));
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final userData = userDoc.data();
    final userEmail = userData?['email'] ?? 'default@example.com';
    final userName = userData?['username'] ?? 'User';

    final now = DateTime.now();
    final formattedDate = DateFormat('yyyy-MM-dd HH:mm:ss').format(now);

    await FirebaseFirestore.instance.collection('tv_bundle_payments').add({
      'uid': uid,
      'provider': selectedProvider,
      'product': selectedProduct,
      'amount_xaf': selectedAmount,
      'fee_xaf': flatFeeXaf,
      'total_xaf': totalXaf,
      'subscription_number': _subscriptionNumberController.text.trim(),
      'timestamp': formattedDate,
      'status': 'PENDING',
    });

    final emailService = EmailService(
      smtpServerName: 'smtp.mailersend.net',
      port: 587,
      username: 'MS_pvqqFv@test-eqvygm0n82zl0p7w.mlsender.net',
      password: 'mssp.DCTxaqd.0p7kx4xnww8g9yjr.m1xI5r2',
    );

    await emailService.sendEmail(
      toEmail: userEmail,
      subject: 'Your TV Bundle Payment Has Been Submitted',
      body: '''
Hello $userName,

You have successfully submitted a TV bundle payment on Prepaid Hub.

Details:
- Provider: $selectedProvider
- Product: $selectedProduct
- Subscription Number: ${_subscriptionNumberController.text.trim()}
- Amount: XAF ${selectedAmount?.toStringAsFixed(0)}
- Fee: XAF ${flatFeeXaf.toStringAsFixed(0)}
- Total: XAF ${totalXaf.toStringAsFixed(0)}
- Status: PENDING

We will process your request shortly.

Thank you for using safyrr!
''',
    );

    await FirebaseFirestore.instance.collection('users').doc(uid).update({
      'balance': userBalance - totalXaf, // Deduct XAF balance
    });

    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('TV Bundle Purchased Successfully')));
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const TransactionScreen()),
    );

    setState(() {
      selectedProvider = null;
      selectedProduct = null;
      selectedAmount = null;
      _subscriptionNumberController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("TV Bundle Purchase")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Image.asset('assets/mobile-withraw.png', height: 120)),
            const SizedBox(height: 20),
            Text("Your Balance: XAF ${userBalance.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            const Text("Select TV Provider", style: TextStyle(fontSize: 16)),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: providers.entries.map((entry) => GestureDetector(
                onTap: () => setState(() {
                  selectedProvider = entry.key;
                  selectedProduct = null;
                  selectedAmount = null;
                }),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: selectedProvider == entry.key ? Colors.brown[200] : Colors.grey[200],
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Image.asset(entry.value, height: 40),
                      const SizedBox(height: 5),
                      Text(entry.key),
                    ],
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 20),
            if (selectedProvider != null)
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(labelText: "Select Product"),
                value: selectedProduct,
                items: products[selectedProvider]!.map((p) => DropdownMenuItem<String>(
                  value: p['label'],
                  child: Text(p['label']),
                )).toList(),
                onChanged: (value) {
                  setState(() {
                    selectedProduct = value;
                    selectedAmount = products[selectedProvider]!.firstWhere((p) => p['label'] == value)['amount'];
                  });
                },
              ),
            if (selectedAmount != null) ...[
              const SizedBox(height: 20),
              Text(
                "Amount: XAF ${selectedAmount!.toStringAsFixed(0)}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              Text(
                "Fee: XAF ${flatFeeXaf.toStringAsFixed(0)}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
              ),
              Text(
                "Total: XAF ${(selectedAmount! + flatFeeXaf).toStringAsFixed(0)}",
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.green),
              ),
            ],
            const SizedBox(height: 20),
            TextFormField(
              controller: _subscriptionNumberController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Subscription Number',
                hintText: 'Enter your decoder number',
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: handleSubmit,
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
  }
}
