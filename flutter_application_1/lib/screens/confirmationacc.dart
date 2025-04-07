import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ConfirmationAcc extends StatefulWidget {
  final String previousPage;
  final String email;
  final String name;
  final String secname;
  final String password;
  final String cardId;

  const ConfirmationAcc({
    required this.previousPage,
    required this.email,
    required this.name,
    required this.secname,
    required this.password,
    required this.cardId,
    Key? key,
  }) : super(key: key);

  @override
  _ConfirmationAccState createState() => _ConfirmationAccState();
}

class _ConfirmationAccState extends State<ConfirmationAcc> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  int _resendCount = 0;
  bool _disableResend = false;
  bool _isCreatingUser = true; // For optional loading indicator

  @override
  void initState() {
    super.initState();
    _createUserAndSendVerification();
  }

  /// Step 1: Create Firebase Auth user and send verification email
  Future<void> _createUserAndSendVerification() async {
    setState(() => _isCreatingUser = true);

    try {
      // Create user in Firebase Auth
      UserCredential userCredential =
          await _auth.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      );
      User? user = userCredential.user;

      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
        // Optionally show a message or do nothing
      }
    } catch (e) {
      // If user creation fails, show an error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating user: $e')),
      );
    } finally {
      setState(() => _isCreatingUser = false);
    }
  }

  /// Resend the verification email
  Future<void> _handleResend() async {
    if (_resendCount < 3) {
      try {
        User? user = _auth.currentUser;
        if (user != null && !user.emailVerified) {
          await user.sendEmailVerification();
          setState(() {
            _resendCount++;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Verification email resent')),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User not found or already verified')),
          );
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error resending email: $e')),
        );
      }
    } else {
      setState(() {
        _disableResend = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resend limit reached')),
      );
    }
  }

  /// Check verification status; if verified, finalize signup
  Future<void> _checkVerificationAndNavigate() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    // Refresh user data
    await user.reload();
    user = _auth.currentUser;

    if (user != null && user.emailVerified) {
      // Step 1: Remove the card from NURFID
      await _dbRef.child('NURFID').child(widget.cardId).remove();

      // Step 2: Create user data in "utilisateur" with coins=0
      // We'll store it under the 'cardId' as the key
      await _dbRef.child('utilisateur').child(widget.cardId).set({
        'coins': 0,
        'email': widget.email,
        'name': widget.name,
        'secname': widget.secname,
      });

      // Step 3: Navigate to accountCreated
      Navigator.pushReplacementNamed(context, '/accountCreated');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Email not yet verified. Please check your inbox.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Email Verification",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    "Please verify your email to complete your signup.",
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child:
                        const Icon(Icons.email, color: Colors.black, size: 28),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "Check your Email",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 5),
                  Text.rich(
                    TextSpan(
                      text: "We sent a verification link to your email:\n",
                      style: const TextStyle(color: Colors.grey),
                      children: [
                        TextSpan(
                          text: widget.email,
                          style: const TextStyle(color: Colors.green),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 25),
                  ElevatedButton(
                    onPressed: _checkVerificationAndNavigate,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text(
                      "I've Verified, Continue",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () {
                      // If user typed the wrong email
                      Navigator.pushReplacementNamed(
                          context, widget.previousPage);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      side: const BorderSide(color: Colors.green),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: const Text(
                      "Wrong Email",
                      style: TextStyle(color: Colors.green),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _disableResend ? null : _handleResend,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          _disableResend ? Colors.grey[300] : Colors.grey[800],
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      minimumSize: const Size(double.infinity, 50),
                    ),
                    child: Text(
                      "Resend Verification Email",
                      style: TextStyle(
                        color: _disableResend ? Colors.black : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Optional: show a loading indicator while creating user
          if (_isCreatingUser)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            ),
        ],
      ),
    );
  }
}
