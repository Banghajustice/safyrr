import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:safyrr/homepage.dart';

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key});

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  late Future<List<Map<String, dynamic>>> _transactionsFuture;

  @override
  void initState() {
    super.initState();
    _transactionsFuture = _fetchAllTransactions();
  }

  Future<List<Map<String, dynamic>>> _fetchAllTransactions() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return [];

    final firestore = FirebaseFirestore.instance;

    // Base Transactions
    final userTransactionsSnap = await firestore
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .orderBy('timestamp', descending: true)
        .get();

    final billPaymentsSnap = await firestore
        .collection('bill_payments')
        .where('userId', isEqualTo: uid)
        .get();

    final taxePaymentsSnap = await firestore
        .collection('taxe_payments')
        .where('userId', isEqualTo: uid)
        .get();

    final tvBundleSnap = await firestore
        .collection('tv_bundle_payments')
        .where('uid', isEqualTo: uid)
        .get();

    final usdtTransfersSnap = await firestore
        .collection('usdt_transfers')
        .where('userId', isEqualTo: uid)
        .get();

    // Transactions
    final transactions = userTransactionsSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': data['type'] ?? 'Transaction',
        'amount': data['amount_xaf'] ?? 0,
        'operator': data['service'] ?? 'Unknown',
        'code': data['pk'] ?? 'Unknown',
        'operator_reference': data['reference'] ?? 'Unknown',
        'status': data['status'] ?? 'Pending',
        'timestamp': (data['createdAt'] as Timestamp?)?.toDate(),
      };
    });

    // Bill Payments
    final billPayments = billPaymentsSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'Bill Payment',
        'platform': data['platform'],
        'contractNumber': data['contractNumber'],
        'amount': data['amountXAF'],
        'status': data['status'],
        'timestamp': (data['timestamp'] as Timestamp?)?.toDate(),
      };
    });

    // Tax Payments
    final taxePayments = taxePaymentsSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'Tax Payment',
        'platform': data['platform'],
        'contractNumber': data['billId'],
        'feeXaf': data['feeXaf'],
        'amount': data['amountXaf'],
        'status': data['status'],
        'timestamp': (data['timestamp'] as Timestamp?)?.toDate(),
      };
    });

    // TV Bundle Payments
    final tvBundles = tvBundleSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'TV Bundle',
        'provider': data['provider'],
        'product': data['product'],
        'subscriptionNumber': data['subscription_number'],
        'amount': data['amount_xaf'],
        'fee_xaf': data['fee_xaf'],
        'total_xaf': data['total_xaf'],
        'status': data['status'],
        'timestamp': (data['timestamp'] as Timestamp?)?.toDate(),
      };
    });

    // USDT Transfers
    final usdtTransfers = usdtTransfersSnap.docs.map((doc) {
      final data = doc.data();
      return {
        'type': 'USDT Transfer',
        'walletAddress': data['walletAddress'],
        'network': data['network'],
        'feeXAF': data['feeXAF'],
        'totalXAF': data['totalXAF'],
        'status': data['status'],
        'timestamp': (data['timestamp'] as Timestamp?)?.toDate(),
      };
    });

    // Combine and sort all
    final allTransactions = [
      ...transactions,
      ...billPayments,
      ...taxePayments,
      ...tvBundles,
      ...usdtTransfers
    ];

    allTransactions.sort((a, b) {
      final aTime = a['timestamp'] ?? DateTime(1970);
      final bTime = b['timestamp'] ?? DateTime(1970);
      return bTime.compareTo(aTime);
    });

    return allTransactions;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        leading: IconButton(
        icon: const Icon(Icons.home),
          onPressed: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const HomePage()),
              (Route<dynamic> route) => false,
            );
          },
        ),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _transactionsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No transactions found.'));
          }

          final txList = snapshot.data!;

          return ListView.builder(
            itemCount: txList.length,
            itemBuilder: (context, index) {
              final tx = txList[index];
              final timestamp = tx['timestamp'];
              final dateStr = (timestamp is Timestamp)
                  ? DateFormat('yyyy-MM-dd – HH:mm').format(timestamp.toDate())
                  : (timestamp is DateTime)
                      ? DateFormat('yyyy-MM-dd – HH:mm').format(timestamp)
                      : 'N/A';



              // Custom rendering for each type
              switch (tx['type']) {
                case 'Bill Payment':
                  return _buildCard(
                    icon: Icons.receipt_long,
                    color: Colors.orange,
                    title: 'Bill: XAF ${tx['totalXAF']}',
                    subtitle:
                        'Platform: ${tx['platform']}\nContract: ${tx['contractNumber']}\nDate: $dateStr\nStatus: ${tx['status']}',
                  );
                case 'Tax Payment':
                  return _buildCard(
                    icon: Icons.account_balance,
                    color: Colors.blueGrey,
                    title: 'Tax: XAF ${tx['totalXaf']}',
                    subtitle:
                        'Platform: ${tx['platform']}\nContract: ${tx['contractNumber']}\nAmount: XAF ${tx['amount']} + Fee: XAF ${tx['fee']}\nDate: $dateStr\nStatus: ${tx['status']}',
                  );
                case 'TV Bundle':
                  return _buildCard(
                    icon: Icons.tv,
                    color: Colors.teal,
                    title: '${tx['provider']} - ${tx['product']} (XAF ${tx['total_xaf']})',
                    subtitle:
                        'Subscription: ${tx['subscriptionNumber']}\nDate: $dateStr\nStatus: ${tx['status']}',
                  );
                case 'USDT Transfer':
                  return _buildCard(
                    icon: Icons.currency_exchange,
                    color: Colors.deepPurple,
                    title: 'USDT: XAF ${tx['totalXAF']} (${tx['network']})',
                    subtitle:
                        'Wallet: ${tx['walletAddress']}\nAmount: XAF ${tx['amount']} + Fee: XAF ${tx['fee']}\nDate: $dateStr\nStatus: ${tx['status']}',
                  );
                default:
                  final isWithdrawal = tx['type'].toLowerCase() == 'withdrawal';
                  return _buildCard(
                    icon: isWithdrawal ? Icons.arrow_upward : Icons.arrow_downward,
                    color: isWithdrawal ? Colors.red : Colors.green,
                    title: '${tx['type']}: XAF ${tx['amount']} via ${tx['operator']}',
                    subtitle:
                      'OPERATOR_ID: ${tx['code']}\nOperator_Reference: ${tx['operator_reference']}\nStatus: ${tx['status']}',
                  );
              }
            },
          );
        },
      ),
    );
  }

  Widget _buildCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
      ),
    );
  }
}
