import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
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
  void _showPopup(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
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

    String cardId = _cardIdController.text.trim();
    String secretCode = _secretCodeController.text.trim();

    if (cardId.isEmpty || secretCode.isEmpty) {
      _showPopup('Please enter both Card ID and Secret Code');
      return;
    }

    try {
      DataSnapshot snapshot = await _dbRef.child(cardId).get();
      if (snapshot.exists) {
        String storedSecret = snapshot.child('secret').value.toString();
        if (storedSecret == secretCode) {
          // Navigate to PersonalInfo and pass the cardId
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
        _showPopup('Card ID not found in our database. Please check again.');
      }
    } catch (e) {
      _showPopup('An error occurred: $e');
    }
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: "Enter $label",
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.grey),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.green, width: 2),
            ),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use Stack to add a responsive background image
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
                  // Title text using Bethany font
                  Text(
                    "Ivend Card Setup",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Bethany', // Custom Bethany font
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Enter your RFID card ID and secret code. This information must match your RFID Card to complete your signup.",
                    style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  ),
                  SizedBox(height: 20),
                  _buildInputField("Card ID", _cardIdController),
                  SizedBox(height: 16),
                  _buildInputField("Secret Code", _secretCodeController),
                  SizedBox(height: 30),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLocked ? null : _checkCardAndCode,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: Text(
                        "Next",
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pushNamed(context, '/requestIvendCard');
                      },
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            const Color.fromARGB(255, 255, 255, 255),
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        side: BorderSide(color: Colors.green),
                      ),
                      child: Text(
                        "I Don’t Have RFID Card",
                        style: TextStyle(color: Colors.green),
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
