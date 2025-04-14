import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class NewRequestIvendCard extends StatefulWidget {
  @override
  _NewRequestIvendCardState createState() => _NewRequestIvendCardState();
}

class _NewRequestIvendCardState extends State<NewRequestIvendCard> {
  final TextEditingController currentCardIdController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController whyController = TextEditingController();

  @override
  void dispose() {
    currentCardIdController.dispose();
    addressController.dispose();
    phoneController.dispose();
    whyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 120, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Request a New Ivend Card",
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                ),
                SizedBox(height: 8),
                Text(
                  "Fill in the details below to request your New Ivend Card.",
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                ),
                SizedBox(height: 20),
                _buildInputField(
                    "Current Ivend Card ID", currentCardIdController),
                SizedBox(height: 16),
                _buildInputField("Postal Address", addressController),
                SizedBox(height: 16),
                _buildInputField("Phone Number", phoneController),
                SizedBox(height: 16),
                _buildInputField("Why do you need a new card?", whyController,
                    maxLines: 4),
                SizedBox(height: 30),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      // Check if user is logged in
                      String? email = FirebaseAuth.instance.currentUser?.email;
                      if (email == null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content:
                                  Text('Please log in to request a new card.')),
                        );
                        return;
                      }

                      // Get form input values
                      String currentCardId = currentCardIdController.text;
                      String address = addressController.text;
                      String phone = phoneController.text;
                      String why = whyController.text;

                      try {
                        // Generate next request ID and save to Firebase
                        String nextId = await generateNextRequestId();
                        await saveRequest(
                            nextId, currentCardId, address, phone, why, email);

                        // Navigate to review screen
                        Navigator.pushNamed(context, '/newrequestreview');
                      } catch (e) {
                        // Handle any errors during Firebase operations
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                              content: Text('Failed to submit request: $e')),
                        );
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      "Request New Card",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Builds a labeled text input field
  Widget _buildInputField(String label, TextEditingController controller,
      {int maxLines = 1}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 6),
        TextField(
          controller: controller,
          maxLines: maxLines,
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

  /// Generates the next request ID by querying the last ID in Firebase
  Future<String> generateNextRequestId() async {
    DatabaseReference ref = FirebaseDatabase.instance.ref('requests');
    Query query = ref.orderByKey().limitToLast(1);
    DataSnapshot snapshot = await query.get();
    if (snapshot.exists) {
      String lastId = snapshot.children.first.key!;
      int nextNumber = int.parse(lastId) + 1;
      return nextNumber.toString().padLeft(8, '0');
    } else {
      return '00000000';
    }
  }

  /// Saves the request data to Firebase Realtime Database
  Future<void> saveRequest(String id, String currentCardId, String address,
      String phone, String why, String email) async {
    DatabaseReference ref = FirebaseDatabase.instance.ref('requests/$id');
    await ref.set({
      'current_card_id': currentCardId,
      'adress': address,
      'phone': phone,
      'why': why,
      'type': 'request to change card',
      'email': email,
    });
  }
}
