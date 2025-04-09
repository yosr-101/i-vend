import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'parametre.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final auth = FirebaseAuth.instance;
  final dbRef = FirebaseDatabase.instance.ref().child('utilisateur');

  String userName = "";
  String cardId = "N/A";
  String coins = "0";
  String userEmail = "No email";

  @override
  void initState() {
    super.initState();
    fetchUserData();
  }

  /// Fetch user data by matching email
  Future<void> fetchUserData() async {
    final user = auth.currentUser;
    if (user != null && user.email != null) {
      final email = user.email!;

      // 1) Query by 'email' in 'utilisateur'
      final query = dbRef.orderByChild('email').equalTo(email);
      final event = await query.once();

      // 2) If a match is found, we get a map of { cardIdKey: { name, coins, email, ... } }
      if (event.snapshot.value != null) {
        final dataMap = Map<String, dynamic>.from(event.snapshot.value as Map);

        // 3) We only expect one child that matches this email, so let's read the first item
        dataMap.forEach((key, value) {
          // 'key' is the card ID (e.g. "25252521")
          // 'value' is a map with { coins, email, name, secname, etc. }

          final userData = Map<String, dynamic>.from(value);
          setState(() {
            cardId = key;
            userName = userData['name'] ?? "Unknown";
            coins = userData['coins']?.toString() ?? "0";
            userEmail = userData['email'] ?? "No email";
          });
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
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
                    username: userName,
                    email: userEmail,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Green Rounded Box
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(25),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Card ID (the key from DB)
                  Text(
                    cardId,
                    style: TextStyle(
                      color: Colors.grey[200], // Light grey color
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 60),
                  // Small "Balance" text
                  Text(
                    "Balance",
                    style: TextStyle(
                      color: Colors.grey[100],
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 5),
                  // Coins
                  Text(
                    "$coins C",
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),

            // Last Transactions Title
            Text(
              "Last Transactions",
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),

            Expanded(
              child: Center(
                child: Text(
                  "No transactions yet.",
                  style: TextStyle(color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
