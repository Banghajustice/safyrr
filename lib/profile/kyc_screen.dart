import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:safyrr/card_screens/card_creation_screen.dart';

class KycScreen extends StatefulWidget {
  @override
  _KycScreenState createState() => _KycScreenState();
}

class _KycScreenState extends State<KycScreen> {
  final _formKey = GlobalKey<FormState>();
  final _secureStorage = const FlutterSecureStorage();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dobController = TextEditingController();

  File? _frontIdImage;
  File? _backIdImage;

  bool _isLoading = false;

  Future<void> _pickImage(bool isFront) async {
    final pickedFile = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        if (isFront) {
          _frontIdImage = File(pickedFile.path);
        } else {
          _backIdImage = File(pickedFile.path);
        }
      });
    }
  }

  Future<String> _uploadImageToStorage(File file, String path) async {
    if (!file.existsSync()) throw Exception("Selected file doesn't exist.");

    final ref = FirebaseStorage.instance.ref().child("$path.jpg");
    await ref.putFile(file);
    return await ref.getDownloadURL();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    if (_frontIdImage == null || _backIdImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please upload both front and back ID images")),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User is not logged in")),
        );
        return;
      }


    setState(() {
      _isLoading = true;
    });

    try {
      final email = _emailController.text.trim();
      //final sanitizedEmail = email.replaceAll(RegExp(r'[^\w]+'), '_');

     final userId = user.uid;

    final frontUrl = await _uploadImageToStorage(
      _frontIdImage!,
      'kyc/$userId/front_id.jpg',
    );

    final backUrl = await _uploadImageToStorage(
      _backIdImage!,
      'kyc/$userId/back_id.jpg',
    );

      final body = {
        "first_name": _firstNameController.text.trim(),
        "last_name": _lastNameController.text.trim(),
        "email": email,
        "phone": _phoneController.text.trim(),
        "dob": _dobController.text.trim(),
        "id_card_front_url": frontUrl,
        "id_card_back_url": backUrl,
      };

      final response = await http.post(
        Uri.parse("https://sandbox.rovicc.com/api/v1/customers/create"),
        headers: {
          "Authorization": "Bearer rv_sandbox_9ddf6ec5621f11f40768518602ddd4736ea9d4d01bf047ed",
          "Content-Type": "application/json",
        },
        body: jsonEncode(body),
      );

      final resBody = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        await _secureStorage.write(key: 'email', value: resBody['data']['email']);
        await _secureStorage.write(key: 'first_name', value: resBody['data']['first_name']);
        await _secureStorage.write(key: 'last_name', value: resBody['data']['last_name']);
        await _secureStorage.write(
            key: 'api_customer_id', value: resBody['data']['api_customer_id'].toString());

        await FirebaseFirestore.instance
            .collection("kyc_submissions")
            .doc(email)
            .set(body);


        Fluttertoast.showToast(
          msg: 'KYC submitted successfully you can now Create your prefered Virtual Card!',
          backgroundColor: Colors.green,
        );

        /*ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(resBody['message'] ?? "KYC submitted successfully can now Create your prefered Virtual Card!")),
        );*/
                Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const CardCreationScreen(),
                      ),
                    );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed: ${resBody['message']}")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Submission failed: $e")),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _selectDob() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(2000, 1, 1),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );
    if (pickedDate != null) {
      _dobController.text = pickedDate.toIso8601String().split("T")[0];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("KYC Verification")),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: SingleChildScrollView(
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(
                        labelText: "First Name",
                        prefixIcon: Icon(Icons.person),
                      ),
                      validator: (value) => value!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(
                        labelText: "Last Name",
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (value) => value!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: "Email",
                        prefixIcon: Icon(Icons.email),
                      ),
                      validator: (value) => value!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: "Phone Number",
                        prefixIcon: Icon(Icons.phone),
                      ),
                      validator: (value) => value!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _dobController,
                      readOnly: true,
                      onTap: _selectDob,
                      decoration: const InputDecoration(
                        labelText: "Date of Birth",
                        prefixIcon: Icon(Icons.cake),
                      ),
                      validator: (value) => value!.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 24),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Upload ID Card Front Image", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 8),
                    _frontIdImage != null
                        ? Image.file(_frontIdImage!, height: 150)
                        : const Text("No image selected"),
                    ElevatedButton.icon(
                      onPressed: () => _pickImage(true),
                      icon: const Icon(Icons.upload),
                      label: const Text("Upload Front ID"),
                    ),
                    const SizedBox(height: 16),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text("Upload ID Card Back Image", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(height: 8),
                    _backIdImage != null
                        ? Image.file(_backIdImage!, height: 150)
                        : const Text("No image selected"),
                    ElevatedButton.icon(
                      onPressed: () => _pickImage(false),
                      icon: const Icon(Icons.upload_file),
                      label: const Text("Upload Back ID"),
                    ),
                    const SizedBox(height: 30),
                    ElevatedButton(
                      onPressed: _submitForm,
                      child: const Text("Submit KYC"),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.5),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
