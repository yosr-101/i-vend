import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChangeEmailCombinedPage extends StatefulWidget {
  @override
  _ChangeEmailCombinedPageState createState() =>
      _ChangeEmailCombinedPageState();
}

class _ChangeEmailCombinedPageState extends State<ChangeEmailCombinedPage> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();

  bool _isLoading = false;
  bool _isPasswordVerified = false;
  bool _awaitingVerification = false;
  int _attempts = 0;

  // Step 1: Verify the user's current password
  Future<void> _verifyPassword() async {
    setState(() {
      _isLoading = true;
    });
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null || user.email == null) {
        throw FirebaseAuthException(
            code: "user-not-found", message: "User not found");
      }
      AuthCredential credential = EmailAuthProvider.credential(
        email: user.email!,
        password: _passwordController.text.trim(),
      );
      await user.reauthenticateWithCredential(credential);
      setState(() {
        _isPasswordVerified = true;
      });
    } on FirebaseAuthException catch (e) {
      setState(() {
        _attempts++;
      });
      _showError("Incorrect password. Attempts: $_attempts/3");
      if (_attempts >= 3) {
        _showError("Too many attempts. Please wait 5 seconds.");
        await Future.delayed(Duration(seconds: 5));
        setState(() {
          _attempts = 0;
        });
      }
    } catch (e) {
      _showError("Error: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Step 2: Update the user's email and send verification
  Future<void> _updateEmail() async {
    setState(() {
      _isLoading = true;
    });
    try {
      User? user = FirebaseAuth.instance.currentUser;
      final String newEmail = _emailController.text.trim();
      if (user == null) {
        throw FirebaseAuthException(
            code: "user-not-found", message: "User not found");
      }
      // Basic email validation
      if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(newEmail)) {
        _showError("Please enter a valid email address.");
        return;
      }
      if (newEmail == user.email) {
        _showError("The new email is the same as your current email.");
        return;
      }
      await user.updateEmail(newEmail);
      await user.sendEmailVerification();
      setState(() {
        _awaitingVerification = true;
      });
      _showSuccess(
          "Verification email sent to $newEmail. Please check your inbox and verify.");
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        _showError("This email is already in use by another account.");
      } else if (e.code == 'invalid-email') {
        _showError("The email address is not valid.");
      } else {
        _showError(e.message ?? "Failed to update email.");
      }
    } catch (e) {
      _showError("Error: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Step 3: Check if the new email has been verified
  Future<void> _checkEmailVerification() async {
    setState(() {
      _isLoading = true;
    });
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
            code: "user-not-found", message: "User not found");
      }
      await user.reload();
      user = FirebaseAuth.instance.currentUser;
      if (user != null && user.emailVerified) {
        _showSuccess("Email verified successfully! Signing you out...");
        await Future.delayed(Duration(seconds: 2));
        await FirebaseAuth.instance.signOut();
        Navigator.popUntil(context, ModalRoute.withName('/signIn'));
      } else {
        _showError(
            "Your email is not yet verified. Please check your inbox or resend the verification email.");
      }
    } catch (e) {
      _showError("Error checking verification: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Optional: Resend verification email
  Future<void> _resendVerificationEmail() async {
    setState(() {
      _isLoading = true;
    });
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        throw FirebaseAuthException(
            code: "user-not-found", message: "User not found");
      }
      await user.sendEmailVerification();
      _showSuccess(
          "Verification email resent to ${user.email}. Please check your inbox.");
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Failed to resend verification email.");
    } catch (e) {
      _showError("Error: ${e.toString()}");
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Show error message via SnackBar
  void _showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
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

  // Show success message via SnackBar
  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  // Reusable input field widget
  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    bool obscureText = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontWeight: FontWeight.bold)),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscureText,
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
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.grey[100],
        elevation: 0,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: _awaitingVerification
            ? _buildVerificationSentForm()
            : (!_isPasswordVerified
                ? _buildPasswordForm()
                : _buildNewEmailForm()),
      ),
    );
  }

  // Form for entering current password
  Widget _buildPasswordForm() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Change My Email",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 10),
        Text(
          "Enter your current password to proceed with changing your email.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        SizedBox(height: 30),
        _buildInputField(
          label: "Password",
          controller: _passwordController,
          obscureText: true,
        ),
        SizedBox(height: 30),
        _isLoading
            ? CircularProgressIndicator()
            : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _verifyPassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text("Verify", style: TextStyle(color: Colors.white)),
                ),
              ),
        SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              side: BorderSide(color: Colors.green),
            ),
            child: Text("Back", style: TextStyle(color: Colors.green)),
          ),
        ),
      ],
    );
  }

  // Form for entering new email
  Widget _buildNewEmailForm() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Enter New Email",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 10),
        Text(
          "Enter your new email address below.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        SizedBox(height: 30),
        _buildInputField(label: "New Email", controller: _emailController),
        SizedBox(height: 30),
        _isLoading
            ? CircularProgressIndicator()
            : SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _updateEmail,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text("Update Email",
                      style: TextStyle(color: Colors.white)),
                ),
              ),
        SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(25),
              ),
              side: BorderSide(color: Colors.green),
            ),
            child: Text("Cancel", style: TextStyle(color: Colors.green)),
          ),
        ),
      ],
    );
  }

  // Form showing verification email sent
  Widget _buildVerificationSentForm() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          "Verification Email Sent",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 10),
        Text(
          "A verification email has been sent to your new email address.\nPlease click the link in that email to verify it.\nAfter verifying, click 'Confirm Verification' below.",
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        SizedBox(height: 30),
        _isLoading
            ? CircularProgressIndicator()
            : Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _checkEmailVerification,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: Text("Confirm Verification",
                          style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: _resendVerificationEmail,
                      style: OutlinedButton.styleFrom(
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                        side: BorderSide(color: Colors.green),
                      ),
                      child: Text("Resend Verification Email",
                          style: TextStyle(color: Colors.green)),
                    ),
                  ),
                ],
              ),
      ],
    );
  }
}
