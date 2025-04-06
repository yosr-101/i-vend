import 'package:flutter/material.dart';
import 'parametre.dart';

class HomeScreen extends StatelessWidget {
  final String userName; // User's name from Firebase
  final String rfidNumber; // RFID number from Firebase
  final String balance; // Balance from Firebase

  HomeScreen({
    required this.userName,
    required this.rfidNumber,
    required this.balance, required String userEmail,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false, // ❌ Removes Back Arrow
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Hi $userName",
          style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ParametrePage(
                      username: "User Name", email: "user@example.com"),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Green Box - RFID & Balance
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    rfidNumber, // Placeholder for now
                    style: TextStyle(color: Colors.grey[300], fontSize: 16),
                  ),
                  SizedBox(height: 60),
                  Text(
                    "Balance",
                    style: TextStyle(color: Colors.grey[300], fontSize: 14),
                  ),
                  SizedBox(height: 5),
                  Text(
                    "$balance C", // Placeholder for now
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            SizedBox(height: 30),

            // Last Transactions Title
            Text(
              "Last Transactions",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),

            SizedBox(height: 10),

            // Placeholder for transactions (can be updated later)
            Expanded(
              child: Center(
                child: Text("No transactions yet.",
                    style: TextStyle(color: Colors.grey)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
