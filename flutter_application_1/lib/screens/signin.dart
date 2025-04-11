import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SignIn extends StatefulWidget {
  @override
  _SignInState createState() => _SignInState();
}

class _SignInState extends State<SignIn> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  bool _isLoading = false;

  void _showPopup(String message, bool isError) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  Future<void> _signInWithEmailAndPassword() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      _showPopup('Please enter both email and password', true);
      return;
    }

    // Check for admin credentials first
    if (email == 'admin@ivend.com') {
      if (password == 'admin') {
        setState(() {
          _isLoading = true;
        });
        _showPopup('Admin login successful!', false);
        await Future.delayed(Duration(milliseconds: 500));
        Navigator.pushReplacementNamed(context, '/adminDashboard');
        setState(() {
          _isLoading = false;
        });
      } else {
        _showPopup('Incorrect admin password', true);
      }
      return;
    }

    // Proceed with Firebase authentication for regular users
    setState(() {
      _isLoading = true;
    });

    try {
      print('Trying to sign in with email: $email');
      final UserCredential userCredential =
          await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      if (userCredential.user != null) {
        print('Sign-in worked! User ID: ${userCredential.user!.uid}');
        _showPopup('Sign-in successful!', false);
        await Future.delayed(Duration(milliseconds: 500));
        Navigator.pushReplacementNamed(context, '/home');
      }
    } on FirebaseAuthException catch (e) {
      print('Firebase error: ${e.code} - ${e.message}');
      switch (e.code) {
        case 'user-not-found':
          _showPopup('User not found. Check your email or sign up.', true);
          break;
        case 'wrong-password':
          _showPopup('Incorrect password. Try again.', true);
          break;
        case 'invalid-email':
          _showPopup('Invalid email format. Fix it.', true);
          break;
        case 'user-disabled':
          _showPopup('This account is disabled. Contact support.', true);
          break;
        case 'too-many-requests':
          _showPopup('Too many tries. Wait a bit and try again.', true);
          break;
        case 'invalid-credential':
          _showPopup('Invalid email or password. Check both.', true);
          break;
        default:
          _showPopup('Sign-in failed: ${e.message}', true);
      }
    } catch (e) {
      print('Unexpected error: $e');
      _showPopup('Something went wrong: $e', true);
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(height: 50),
                Text("Sign In",
                    style:
                        TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                _buildInputField("Email Address", _emailController),
                SizedBox(height: 16),
                _buildInputField("Password", _passwordController,
                    isPassword: true),
                SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _signInWithEmailAndPassword,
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
                              strokeWidth: 2,
                            ),
                          )
                        : Text("Sign In",
                            style: TextStyle(color: Colors.white)),
                  ),
                ),
                SizedBox(height: 10),
                Center(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.pushNamed(context, '/forgotPassword');
                    },
                    child: Text(
                      "Forgot Password?",
                      style: TextStyle(color: Colors.green, fontSize: 14),
                    ),
                  ),
                ),
                SizedBox(height: 60),
                Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text("Don't have an Account?",
                          style: TextStyle(color: Colors.grey, fontSize: 12)),
                      SizedBox(width: 5),
                      GestureDetector(
                        onTap: () {
                          Navigator.pushNamed(context, '/ivendCardSetup');
                        },
                        child: Text("Sign Up",
                            style: TextStyle(
                                color: Colors.green,
                                fontSize: 12,
                                fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputField(String label, TextEditingController controller,
      {bool isPassword = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: isPassword,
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
}
