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
      // Query by 'email' in 'utilisateur'
      final query = dbRef.orderByChild('email').equalTo(email);
      final event = await query.once();

      // If a match is found, we get a map of { cardIdKey: { name, coins, email, etc. } }
      if (event.snapshot.value != null) {
        final dataMap = Map<String, dynamic>.from(event.snapshot.value as Map);
        // Read the first matching item
        dataMap.forEach((key, value) {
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
      // Extend the body behind the AppBar so the background image is full-screen.
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        // "Hi, userName" text using Bethany font
        title: Text(
          "Hi, $userName",
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black,
            fontFamily: 'Bethany',
          ),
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
      body: Container(
        width: double.infinity,
        height: double.infinity,
        // Full-screen background image that scales to any device size.
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/homebg.png'),
            fit: BoxFit.cover,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Add space at the top to prevent overlapping with the AppBar.
              SizedBox(height: kToolbarHeight + 40),
              // Replace the green box with a card background image (cardh.png)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/cardh.png'),
                    fit: BoxFit.cover,
                  ),
                  borderRadius: BorderRadius.circular(25),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card ID (the key from DB)
                    Text(
                      cardId,
                      style: TextStyle(
                        color: Colors.grey[200],
                        fontSize: 22,
                      ),
                    ),
                    SizedBox(height: 60),
                    // "Balance" text
                    Text(
                      "Balance",
                      style: TextStyle(
                        color: Colors.grey[100],
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 5),
                    // Coins display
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
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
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
      ),
    );
  }
}
