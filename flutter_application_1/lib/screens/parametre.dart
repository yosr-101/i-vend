import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/screens/change_password.dart';
import 'package:flutter_application_1/screens/join_mvt.dart';
import 'change_mail.dart';
import 'request_new_card.dart';

class ParametrePage extends StatelessWidget {
  final String username;
  final String email;

  ParametrePage({required this.username, required this.email});

  Widget _buildListItem(IconData icon, String title, VoidCallback onTap) {
    return Column(
      children: [
        ListTile(
          leading: Icon(icon, color: Colors.green),
          title: Text(title, style: TextStyle(fontSize: 16)),
          onTap: onTap,
        ),
        Divider(thickness: 1, color: Colors.grey[300]),
      ],
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    // 1) Sign out of Firebase
    await FirebaseAuth.instance.signOut();

    // 2) (Optional) Clear any onboarding flag if you want to re-show onboarding
    final prefs = await SharedPreferences.getInstance();
    // prefs.remove('hasSeenOnboarding');
    // or prefs.setBool('hasSeenOnboarding', false);

    // 3) Reset the nav stack and send them to the Join screen (or signIn)
    Navigator.pushNamedAndRemoveUntil(context, '/signIn', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Full-screen background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/parambg.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: 20),
                  // Username in Bethany font
                  Text(
                    username,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Bethany',
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    email,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                  SizedBox(height: 30),
                  Text(
                    "My Account",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  _buildListItem(Icons.lock, "Change My Password", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => ChangePasswordScreen()),
                    );
                  }),
                  _buildListItem(Icons.logout, "Log Out", () {
                    _handleLogout(context);
                  }),
                  SizedBox(height: 30),
                  Text(
                    "My Card",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 10),
                  _buildListItem(Icons.credit_card, "Request Another Card", () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => NewRequestIvendCard(),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
