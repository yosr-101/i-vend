import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        //automaticallyImplyLeading: false, // No back arrow
        backgroundColor: Colors.grey[100],
        elevation: 0,
      ),
      body: Padding(
        padding: EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(height: 20),
            Text(
              username,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 5),
            Text(
              email,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            SizedBox(height: 30),
            Text("My Account",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            _buildListItem(Icons.lock, "Change My Password", () {
              // Navigate to Change Password Page
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => ChangePasswordScreen()),
              );
            }),
            _buildListItem(Icons.email, "Change My Email", () {
              Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (context) => ChangeEmailCombinedPage()),
              );
            }),
            _buildListItem(Icons.logout, "Log Out", () {
              // Handle Log Out
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => JoinMvt()),
              );
            }),
            SizedBox(height: 30),
            Text("My Card",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            _buildListItem(Icons.credit_card, "Request Another Card", () {
              // Navigate to Request Card Page
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (context) => NewRequestIvendCard()));
            }),
            _buildListItem(Icons.info, "Card Info", () {
              // Navigate to Card Info Page
            }),
          ],
        ),
      ),
    );
  }
}
