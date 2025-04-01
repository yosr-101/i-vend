import 'package:flutter/material.dart';
import 'ivend_card_setup.dart';

class JoinMvt extends StatelessWidget {
  const JoinMvt({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // If you don't need an AppBar, you can remove this.
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          // Center vertically
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Centered logo
            Center(
              child: Image.asset(
                'assets/images/logo1.png',
                height: 150, // Adjust the size as needed
              ),
            ),
            const SizedBox(height: 20),
            // Title under the logo
            const Text(
              "Joining the Movement",
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 40),
            // Sign Up button (green with white text)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Navigate to IvendCardSetup Page
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => IvendCardSetup(),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                child: const Text(
                  "Sign Up",
                  style: TextStyle(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Login button (white with green border and text)
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Add your Login navigation or logic here
                  Navigator.pushNamed(context, '/signIn');
                },
                style: ElevatedButton.styleFrom(
                  side: const BorderSide(color: Colors.green, width: 2),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  backgroundColor: Colors.white,
                ),
                child: const Text(
                  "Login",
                  style: TextStyle(fontSize: 16, color: Colors.green),
                ),
              ),
            ),
            const SizedBox(height: 30),
            // Terms of Service and Privacy Policy text
            RichText(
              textAlign: TextAlign.center,
              text: const TextSpan(
                text: "By continuing, you agree to our ",
                style: TextStyle(color: Colors.grey, fontSize: 14),
                children: [
                  TextSpan(
                    text: "Terms of Service",
                    style: TextStyle(
                      color: Colors.green,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  TextSpan(
                    text: " and ",
                    style: TextStyle(color: Colors.grey),
                  ),
                  TextSpan(
                    text: "Privacy Policy",
                    style: TextStyle(
                      color: Colors.green,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                  TextSpan(text: "."),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
