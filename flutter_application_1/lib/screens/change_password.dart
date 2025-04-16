import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class ChangePasswordScreen extends StatelessWidget {
  final TextEditingController _emailController = TextEditingController();

  // Function to reset password using Firebase
  Future<void> _resetPassword(BuildContext context) async {
    final String enteredEmail = _emailController.text.trim();
    final User? currentUser = FirebaseAuth.instance.currentUser;

    // Ensure a user is signed in.
    if (currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("No user is currently signed in."),
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    // Check that the entered email matches the current user's email.
    if (enteredEmail != currentUser.email) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("The entered email does not match your account email."),
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    // Query the "utilisateur" node searching for a record matching the current user's email.
    try {
      final DatabaseReference usersRef =
          FirebaseDatabase.instance.ref("utilisateur");
      final DataSnapshot snapshot =
          await usersRef.orderByChild("email").equalTo(currentUser.email).get();

      if (!snapshot.exists) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("User record not found in the database."),
            duration: Duration(seconds: 4),
          ),
        );
        return;
      }

      // If found, send the password reset email.
      await FirebaseAuth.instance.sendPasswordResetEmail(email: enteredEmail);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("A password reset link has been sent to your email."),
          duration: Duration(seconds: 4),
        ),
      );

      // After successful reset, navigate the user back to the home screen.
      Future.delayed(Duration(seconds: 4), () {
        Navigator.pushReplacementNamed(context, '/home');
      });
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Error: ${error.toString()}"),
          duration: Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Use a full-screen background image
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Text(
                    "Change Password",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Bethany', // Custom font
                      color: Colors.black,
                    ),
                  ),
                ),
                SizedBox(height: 10),
                Center(
                  child: Text(
                    "Enter your current email to reset your password",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                      fontFamily: 'Bethany',
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: 20),
                _buildInputField("Email Address", _emailController),
                SizedBox(height: 40),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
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
                      onPressed: () => _resetPassword(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: Text(
                        "Next",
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

  // Widget for building the input field.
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
          decoration: InputDecoration(
            hintText: "Enter $label",
            hintStyle: TextStyle(fontFamily: 'Bethany'),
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
