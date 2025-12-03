import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:safyrr/homepage.dart';
import 'kyc_screen.dart'; // Placeholder screen, you'll implement it later

class UserProfileScreen extends StatelessWidget {
  final String userId;

  const UserProfileScreen({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
     appBar: AppBar(
  title: const Text('User Profile'),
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
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('User not found.'));
          }

          final userData = snapshot.data!.data() as Map<String, dynamic>;
          final createdAt = userData['createdAt']?.toDate();
          final formattedDate = createdAt != null
              ? DateFormat('yyyy-MM-dd HH:mm').format(createdAt)
              : 'N/A';

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _buildTile(Icons.perm_identity, 'User ID', userData['uid']),
              _buildTile(Icons.person, 'Username', userData['username']),
              _buildTile(Icons.phone, 'Phone', userData['phone']),
              _buildTile(Icons.email, 'Email', userData['email']),
              _buildTile(Icons.date_range, 'Created At', formattedDate),
              _buildTile(Icons.public, 'Country', userData['country']),
              _buildTile(Icons.monetization_on, 'Currency', userData['currency']),
              const SizedBox(height: 20),

              /*Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'KYC',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                    ),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => KycScreen()),
                      );
                    },
                    child: const Text('Submit KYC'),
                  ),
                ],
              ),*/
            ],
          );
        },
      ),
    );
  }

  Widget _buildTile(IconData icon, String label, String value) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      leading: Icon(icon, color: Colors.blue),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
      subtitle: Text(value),
    );
  }
}
