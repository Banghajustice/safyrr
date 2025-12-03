import 'package:flutter/material.dart';

class CustomCardWidget extends StatelessWidget {
  final String balance;
  final String cardNumber;
  final String expiry;
  final String cardType; // "Mastercard" or "Visa"
  final String firstName;
  final String lastName;

  const CustomCardWidget({
    super.key,
    required this.balance,
    required this.cardNumber,
    required this.expiry,
    required this.cardType,
    required this.firstName,
    required this.lastName,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      decoration: BoxDecoration(
        image: const DecorationImage(
          image: AssetImage("assets/newback.png"),
          fit: BoxFit.cover,
        ),
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Balance and logo
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  balance,
                  style: const TextStyle(
                    color: Colors.blue,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                width: 40,
                height: 40,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white,
                ),
                child: ClipOval(
                  child: Image.asset('assets/safyrrr.jpeg', fit: BoxFit.cover),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              cardNumber,
              style: const TextStyle(
                color: Color(0xFFD18F1F),
                fontSize: 20,
                letterSpacing: 3.0,
              ),
            ),
          ),
          const SizedBox(height: 16),
          // Cardholder Name
          Text(
            '$firstName $lastName',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          // Expiry and Logo
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('EXPIRE', style: TextStyle(color: Colors.blue)),
                  Text(expiry, style: const TextStyle(color: Color(0xFFD18F1F))),
                ],
              ),
              Image.asset(
                cardType == "Visa"
                    ? 'assets/visa-logo.png'
                    : 'assets/Mastercard-logo.png',
                width: 60,
              ),
            ],
          ),
        ],
      ),
    );
  }
}