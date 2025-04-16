import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'personal_info.dart'; // Ensure correct path to PersonalInfo

class IvendCardSetup extends StatefulWidget {
  @override
  _IvendCardSetupState createState() => _IvendCardSetupState();
}

class _IvendCardSetupState extends State<IvendCardSetup> {
  final TextEditingController _cardIdController = TextEditingController();
  final TextEditingController _secretCodeController = TextEditingController();
  int _attempts = 0;
  bool _isLocked = false;

  final DatabaseReference _dbRef =
      FirebaseDatabase.instance.ref().child('NURFID');

  // Show a SnackBar pop-up
  void _showPopup(String message, {bool isError = true}) {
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

  // Verify card ID and secret code
  Future<void> _checkCardAndCode() async {
    if (_isLocked) {
      _showPopup('Too many failed attempts. Please try again later.');
      return;
    }

    final cardId = _cardIdController.text.trim();
    final secretCode = _secretCodeController.text.trim();

    if (cardId.isEmpty || secretCode.isEmpty) {
      _showPopup('Please enter both Card ID and Secret Code.');
      return;
    }

    try {
      final snapshot = await _dbRef.child(cardId).get();
      if (snapshot.exists) {
        final storedSecret = snapshot.child('secret').value.toString();
        if (storedSecret == secretCode) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => PersonalInfo(cardId: cardId),
            ),
          );
        } else {
          _attempts++;
          if (_attempts >= 3) {
            _isLocked = true;
            _showPopup('Too many failed attempts. Please try again later.');
          } else {
            _showPopup('Incorrect secret code. Attempt $_attempts of 3.');
          }
        }
      } else {
        _showPopup('Card ID not found. Please check again.');
      }
    } catch (e) {
      _showPopup('An error occurred: $e');
    }
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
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
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image that fills the entire screen
          Positioned.fill(
            child: Image.asset(
              'assets/images/setupcardbg.png',
              fit: BoxFit.cover,
            ),
          ),
          // Foreground content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ivend Card Setup',
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Bethany',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Enter your RFID card ID and secret code. This information must match your card to complete signup.',
                    style: TextStyle(
                        fontSize: 14,
                        color: const Color.fromARGB(255, 0, 0, 0)),
                  ),
                  const SizedBox(height: 20),
                  _buildInputField('Card ID', _cardIdController),
                  const SizedBox(height: 16),
                  _buildInputField('Secret Code', _secretCodeController),
                  const SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLocked ? null : _checkCardAndCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text('Next',
                          style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/requestIvendCard'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        backgroundColor: Color.fromARGB(255, 252, 255, 236),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        side: const BorderSide(color: Colors.green),
                      ),
                      child: const Text('I don’t have an RFID card',
                          style: TextStyle(color: Colors.green)),
                    ),
                  ),

                  // Bottom prompt: Already have an account? Sign in
                  const SizedBox(height: 20),
                  Center(
                    child: RichText(
                      text: TextSpan(
                        text: 'Already have an account? ',
                        style: const TextStyle(
                            color: Color.fromARGB(255, 0, 0, 0), fontSize: 14),
                        children: [
                          WidgetSpan(
                            child: GestureDetector(
                              onTap: () => Navigator.pushReplacementNamed(
                                  context, '/signIn'),
                              child: const Text(
                                'Sign in',
                                style: TextStyle(
                                  color: Color.fromARGB(255, 13, 50, 15),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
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
          ),
        ],
      ),
    );
  }
}
