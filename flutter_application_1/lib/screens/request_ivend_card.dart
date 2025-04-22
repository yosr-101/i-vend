import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/services.dart';

class RequestIvendCard extends StatefulWidget {
  @override
  _RequestIvendCardState createState() => _RequestIvendCardState();
}

class _RequestIvendCardState extends State<RequestIvendCard> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();

  void _showPopup(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _submitRequest() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      _showPopup('Please enter your full name', isError: true);
      return;
    }
    final emailRegex = RegExp(r'^[^@]+@[^@]+\.[^@]+');
    if (email.isEmpty || !emailRegex.hasMatch(email)) {
      _showPopup('Please enter a valid email address', isError: true);
      return;
    }
    if (phone.isEmpty || !RegExp(r'^[0-9]{8}$').hasMatch(phone)) {
      _showPopup('Phone number must be exactly 8 digits', isError: true);
      return;
    }
    if (address.isEmpty) {
      _showPopup('Please enter your address', isError: true);
      return;
    }

    try {
      final ref = FirebaseDatabase.instance.ref().child('requests').push();
      await ref.set({
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'current_card_id': '',
        'type': 'request for new ivend card',
        'why': 'new user',
      });

      _showPopup('Request submitted! We will contact you soon.');
      await Future.delayed(const Duration(seconds: 2));
      Navigator.pop(context);
    } catch (e) {
      _showPopup('Submission failed: $e', isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/RIC.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.black),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: Text(
                    'Request an Ivend Card',
                    style: const TextStyle(
                      fontFamily: 'Bethany',
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'To access the app, you need an RFID card. Submit your request by providing your details, and we’ll issue a card for you. Once received, you can activate it during signup.',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        const SizedBox(height: 20),
                        _buildInputField('Full Name', _nameController),
                        const SizedBox(height: 16),
                        _buildInputField('Email Address', _emailController),
                        const SizedBox(height: 16),
                        _buildInputField('Phone Number', _phoneController),
                        const SizedBox(height: 16),
                        _buildInputField('Address', _addressController),
                        const SizedBox(height: 30),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _submitRequest,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(25),
                              ),
                            ),
                            child: const Text(
                              'Request Card',
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: label == 'Phone Number'
              ? TextInputType.number
              : TextInputType.text,
          inputFormatters: label == 'Phone Number'
              ? [FilteringTextInputFormatter.digitsOnly]
              : [],
          maxLength: label == 'Phone Number' ? 8 : null,
          decoration: InputDecoration(
            hintText: 'Enter $label',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: const BorderSide(color: Colors.green, width: 2),
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            counterText: label == 'Phone Number' ? '' : null,
          ),
        ),
      ],
    );
  }
}
