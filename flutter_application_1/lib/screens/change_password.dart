import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChangePasswordScreen extends StatefulWidget {
  @override
  _ChangePasswordScreenState createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _isLoading = false;
  String _debugMessage = "";
  User? currentUser;

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  Future<void> _initializeUser() async {
    currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null && currentUser!.email != null) {
      setState(() {
        _emailController.text = currentUser!.email!;
        _debugMessage = "Current user: ${currentUser!.email}";
      });
    } else {
      setState(() {
        _debugMessage = "No user is currently signed in.";
      });
    }
  }

  Future<void> _resetPassword(BuildContext context) async {
    if (_emailController.text.trim().isEmpty) {
      _showMessage("Please enter your email address", isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
      _debugMessage = "Attempting to send reset email...";
    });

    try {
      // Direct approach - don't check current user, just send the reset email
      final String email = _emailController.text.trim();

      // Add a print statement for debugging
      print("Sending password reset email to: $email");

      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);

      setState(() {
        _debugMessage = "Reset email sent successfully to $email";
      });

      _showMessage("Password reset link sent to $email", isError: false);

      // Navigate back after delay
      Future.delayed(Duration(seconds: 3), () {
        if (mounted) {
          Navigator.of(context).pop();
        }
      });
    } on FirebaseAuthException catch (e) {
      // Handle specific Firebase Auth errors
      String errorMessage;

      switch (e.code) {
        case 'user-not-found':
          errorMessage = "No user found with this email address.";
          break;
        case 'invalid-email':
          errorMessage = "The email address is invalid.";
          break;
        case 'too-many-requests':
          errorMessage = "Too many requests. Please try again later.";
          break;
        default:
          errorMessage = "Error: ${e.message ?? e.code}";
      }

      setState(() {
        _debugMessage = "Firebase Auth Error: ${e.code} - ${e.message}";
      });

      _showMessage(errorMessage, isError: true);
    } catch (e) {
      setState(() {
        _debugMessage = "General Error: $e";
      });
      _showMessage("An error occurred: $e", isError: true);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message, {required bool isError}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/changepwd.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Reset Password",
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'Bethany',
                    color: Colors.black,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  "Enter your email to receive a password reset link",
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey,
                    fontFamily: 'Bethany',
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20),
                _buildInputField("Email Address", _emailController),
                SizedBox(height: 40),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      onPressed:
                          _isLoading ? null : () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        side: BorderSide(color: Colors.green),
                      ),
                      child: Text(
                        "Back",
                        style: TextStyle(
                          color: Colors.green,
                          fontFamily: 'Bethany',
                        ),
                      ),
                    ),
                    SizedBox(height: 12),
                    ElevatedButton(
                      onPressed:
                          _isLoading ? null : () => _resetPassword(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: _isLoading
                          ? SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.0,
                              ),
                            )
                          : Text(
                              "Send Reset Link",
                              style: TextStyle(
                                color: Colors.white,
                                fontFamily: 'Bethany',
                              ),
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontFamily: 'Bethany',
          ),
        ),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          keyboardType: TextInputType.emailAddress,
          decoration: InputDecoration(
            hintText: "Enter $label",
            hintStyle: TextStyle(fontFamily: 'Bethany'),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: Colors.black),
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
}
