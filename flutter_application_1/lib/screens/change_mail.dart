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
  int _attempts = 0;

  // Verify the password using Firebase reauthentication.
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

      // If the password is correct, reveal the new email input.
      setState(() {
        _isPasswordVerified = true;
      });
    } on FirebaseAuthException catch (e) {
      setState(() {
        _attempts++;
      });
      _showError("Incorrect password. Please try again.");
      if (_attempts >= 3) {
        _showError("Too many attempts. Please wait a moment.");
        // Reset the attempts after a delay to prevent spam.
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

  // Update the email using Firebase Auth and then sign the user out.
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

      await user.updateEmail(newEmail);
      await user.sendEmailVerification();

      // Sign out the user after updating email.
      await FirebaseAuth.instance.signOut();

      _showSuccess(
          "Email updated successfully! Please sign in with your new email.");
    } on FirebaseAuthException catch (e) {
      _showError(e.message ?? "Failed to update email");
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

  // Display an error message using a SnackBar styled like in the sign‑in page.
  void _showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  // Display a success message using a SnackBar styled like in the sign‑in page.
  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.all(20),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
    // After the message, navigate to the sign in screen.
    Future.delayed(Duration(seconds: 4), () {
      Navigator.popUntil(context, ModalRoute.withName('/signIn'));
    });
  }

  // Build input field widget.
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
        child:
            _isPasswordVerified ? _buildNewEmailForm() : _buildPasswordForm(),
      ),
    );
  }

  // Form to enter the current password.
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
          "Please enter your current password to continue.",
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

  // Form to enter the new email after password verification.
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
          "Please enter your new email address.",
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
}
