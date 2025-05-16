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

  // Background image asset path
  final String _bgImage = 'assets/images/mail.png';

  int _resendCount = 0;
  bool _disableResend = false;
  bool _isCreatingUser = true;

  @override
  void initState() {
    super.initState();
    _createUserAndSendVerification();
  }

  Future<void> _createUserAndSendVerification() async {
    setState(() => _isCreatingUser = true);
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: widget.email,
        password: widget.password,
      );
      final user = userCredential.user;
      if (user != null && !user.emailVerified) {
        await user.sendEmailVerification();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error creating user: \$e')),
      );
    } finally {
      setState(() => _isCreatingUser = false);
    }
  }

  Future<void> _handleResend() async {
    if (_resendCount < 3) {
      try {
        final user = _auth.currentUser;
        if (user != null && !user.emailVerified) {
          await user.sendEmailVerification();
          setState(() => _resendCount++);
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
          SnackBar(content: Text('Error resending email: \$e')),
        );
      }
    } else {
      setState(() => _disableResend = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Resend limit reached')),
      );
    }
  }

  Future<void> _checkVerificationAndNavigate() async {
    var user = _auth.currentUser;
    if (user == null) return;
    await user.reload();
    user = _auth.currentUser;

    if (user != null && user.emailVerified) {
      await _dbRef.child('NURFID').child(widget.cardId).remove();
      await _dbRef.child('utilisateur').child(widget.cardId).set({
        'coins': 0,
        'email': widget.email,
        'name': widget.name,
        'secname': widget.secname,
      });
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
      // Make scaffold background transparent to show the image
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          // Fullscreen background image
          Positioned.fill(
            child: Image.asset(
              _bgImage,
              fit: BoxFit.cover,
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    "Email Verification",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Bethany', // Custom font family
                    ),
                  ),
                  const SizedBox(height: 5),
                  const Text(
                    "Please verify your email to complete your signup.",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.green[100]?.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.email,
                      color: Colors.black,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 15),
                  const Text(
                    "Check your Email",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text.rich(
                    TextSpan(
                      text: "We sent a verification link to your email:\n",
                      style: const TextStyle(
                        color: Colors.grey,
                      ),
                      children: [
                        TextSpan(
                          text: widget.email,
                          style: const TextStyle(
                            color: Colors.green,
                          ),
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
                      style: TextStyle(
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => Navigator.pushReplacementNamed(
                      context,
                      widget.previousPage,
                    ),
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
                      style: TextStyle(
                        color: Colors.green,
                      ),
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
