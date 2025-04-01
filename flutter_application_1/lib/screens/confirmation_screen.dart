import 'package:flutter/material.dart';

class ConfirmationScreen extends StatefulWidget {
  final String previousPage; // Identifies where the user came from

  ConfirmationScreen({required this.previousPage});

  @override
  _ConfirmationScreenState createState() => _ConfirmationScreenState();
}

class _ConfirmationScreenState extends State<ConfirmationScreen> {
  final TextEditingController _codeController = TextEditingController();
  final String correctCode = "123456"; // Change this to match your backend

  void _checkCode() {
    if (_codeController.text == correctCode) {
      // Navigate based on the previous page
      if (widget.previousPage == '/forgotPassword') {
        Navigator.pushReplacementNamed(context, '/signIn'); // Forgot Password → Page X
      } else if (widget.previousPage == '/personalInfo') {
        Navigator.pushReplacementNamed(context, '/accountCreated'); // Personal Info → Page Z
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              maxLength: 6,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, letterSpacing: 8),
              decoration: InputDecoration(
                hintText: "Enter Confirmation Code",
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(color: Colors.green, width: 2),
                ),
              ),
              onChanged: (value) {
                if (value.length == 6) {
                  _checkCode();
                }
              },
            ),
            SizedBox(height: 30),
            OutlinedButton(
              onPressed: () {
                // Handle wrong email case
              },
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                side: BorderSide(color: Colors.green),
              ),
              child: Text("Wrong Email", style: TextStyle(color: Colors.green)),
            ),
            SizedBox(height: 12),
            ElevatedButton(
              onPressed: () {
                // Handle resend code
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey[800],
                padding: EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
              ),
              child: Text("Resend", style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
