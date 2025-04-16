import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/admin/param_admin.dart';
import 'package:firebase_database/firebase_database.dart';

class ReviewRequestPage extends StatefulWidget {
  final String userName;
  final String userEmail;

  const ReviewRequestPage({
    Key? key,
    required this.userName,
    required this.userEmail,
  }) : super(key: key);

  @override
  State<ReviewRequestPage> createState() => _ReviewRequestPageState();
}

class _ReviewRequestPageState extends State<ReviewRequestPage> {
  // Filter: 0 = New Card, 1 = Change Card, null = All.
  int? selectedFilter;

  // Whether we are showing the search text field in the header.
  bool isSearching = false;
  String searchQuery = "";

  // List to store requests from Firebase
  List<Map<String, dynamic>> requests = [];

  // Firebase database reference
  final DatabaseReference _database = FirebaseDatabase.instance.ref();

  // Loading state
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    // Fetch requests when the widget initializes
    _fetchRequests();
  }

  // Fetch requests from Firebase
  Future<void> _fetchRequests() async {
    setState(() {
      isLoading = true;
    });

    try {
      // Get a reference to the 'requests' node
      DatabaseEvent event = await _database.child('requests').once();

      if (event.snapshot.exists) {
        Map<dynamic, dynamic> requestsData =
            event.snapshot.value as Map<dynamic, dynamic>;

        // Convert Firebase data to our list format
        List<Map<String, dynamic>> fetchedRequests = [];

        requestsData.forEach((key, value) {
          // Convert each request to our format
          Map<String, dynamic> request = {
            "id": key,
            "name": _getNameFromEmail(value['email'] ?? "Unknown"),
            "requestType":
                value['type'] == "request a new ivend card" ? "new" : "change",
            "date": _getCurrentDate(), // Using current date as example
            "address": value['adress'] ?? "",
            "email": value['email'] ?? "",
            "phone": value['phone'] ?? "",
            "why": value['why'] ?? "",
            "isUnread": true,
          };

          fetchedRequests.add(request);
        });

        setState(() {
          requests = fetchedRequests;
          isLoading = false;
        });
      } else {
        setState(() {
          requests = [];
          isLoading = false;
        });
      }
    } catch (error) {
      print("Error fetching requests: $error");
      setState(() {
        isLoading = false;
      });
    }
  }

  // Extract name from email (simple method to show a name when not available)
  String _getNameFromEmail(String email) {
    if (email.isEmpty) return "Unknown";
    return email
        .split('@')[0]
        .split('.')
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() + e.substring(1) : "")
        .join(" ");
  }

  // Get current date in the format used in UI
  String _getCurrentDate() {
    DateTime now = DateTime.now();
    return "${now.day} Mars ${now.year}";
  }

  // Delete a request from Firebase
  Future<void> _deleteRequest(String requestId) async {
    try {
      await _database.child('requests').child(requestId).remove();
      // Remove from local list
      setState(() {
        requests.removeWhere((request) => request["id"] == requestId);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Request deleted successfully")),
      );
    } catch (error) {
      print("Error deleting request: $error");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to delete request")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Filter the list based on the selected filter and search query.
    List<Map<String, dynamic>> filteredRequests = requests.where((req) {
      if (selectedFilter == 0 && req["requestType"] != "new") {
        return false;
      }
      if (selectedFilter == 1 && req["requestType"] != "change") {
        return false;
      }
      return searchQuery.isEmpty ||
          (req["name"]
              .toString()
              .toLowerCase()
              .contains(searchQuery.toLowerCase()));
    }).toList();

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Hi ${widget.userName}",
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ParametrePage(
                    username: widget.userName,
                    email: widget.userEmail,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: either the "Requests" title OR the search field.
            isSearching ? _buildSearchField() : _buildHeaderRow(),
            const SizedBox(height: 8),
            // Filter row: filter buttons on the extreme left.
            Row(
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(60, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor:
                        selectedFilter == 0 ? Colors.white : Colors.black,
                    backgroundColor:
                        selectedFilter == 0 ? Colors.green : Colors.transparent,
                    textStyle: const TextStyle(fontSize: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: const BorderSide(color: Colors.grey),
                  ),
                  onPressed: () {
                    setState(() {
                      selectedFilter = (selectedFilter == 0) ? null : 0;
                    });
                  },
                  child: const Text("New Card Req"),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(60, 28),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor:
                        selectedFilter == 1 ? Colors.white : Colors.black,
                    backgroundColor:
                        selectedFilter == 1 ? Colors.green : Colors.transparent,
                    textStyle: const TextStyle(fontSize: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: const BorderSide(color: Colors.grey),
                  ),
                  onPressed: () {
                    setState(() {
                      selectedFilter = (selectedFilter == 1) ? null : 1;
                    });
                  },
                  child: const Text("Change Card Req"),
                ),
                const Spacer(),
                // Refresh button
                IconButton(
                  icon: const Icon(Icons.refresh),
                  onPressed: _fetchRequests,
                ),
              ],
            ),
            const SizedBox(height: 16),
            // List of green request boxes.
            Expanded(
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.green))
                  : filteredRequests.isEmpty
                      ? const Center(child: Text("No requests found"))
                      : ListView.builder(
                          itemCount: filteredRequests.length,
                          itemBuilder: (context, index) {
                            Map<String, dynamic> request =
                                filteredRequests[index];
                            return GestureDetector(
                              onTap: () {
                                // Mark as read on tap.
                                setState(() {
                                  request["isUnread"] = false;
                                });
                                _showRequestDetails(
                                  context,
                                  id: request["id"] ?? "",
                                  name: request["name"] ?? "",
                                  requestType: request["requestType"] ?? "",
                                  date: request["date"] ?? "",
                                  address: request["address"] ?? "",
                                  email: request["email"] ?? "",
                                  phone: request["phone"] ?? "",
                                  why: request["why"] ?? "",
                                );
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.green,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Row with name in white and the yellow unread circle inline.
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            request["name"] ?? "",
                                            style: const TextStyle(
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                        if (request["isUnread"] == true)
                                          Container(
                                            width: 16,
                                            height: 16,
                                            decoration: const BoxDecoration(
                                              color: Colors.yellow,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    // Row for blurred request title and date.
                                    Row(
                                      children: [
                                        Expanded(
                                          child: ClipRRect(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            child: BackdropFilter(
                                              filter: ImageFilter.blur(
                                                  sigmaX: 5, sigmaY: 5),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 8,
                                                        vertical: 4),
                                                color: Colors.white
                                                    .withOpacity(0.5),
                                                child: Text(
                                                  request["requestType"] ==
                                                          "new"
                                                      ? "Request For New Ivend Card"
                                                      : "Request To Change Ivend Card",
                                                  style: const TextStyle(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.w600,
                                                    color: Colors.black,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          request["date"] ?? "",
                                          style: const TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.black,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }

  /// Builds the header row with the "Requests" title and a search icon.
  Widget _buildHeaderRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Requests",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.search),
          onPressed: () {
            setState(() {
              isSearching = true;
            });
          },
        ),
      ],
    );
  }

  /// Builds the search text field that replaces the header when searching.
  Widget _buildSearchField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: TextField(
        autofocus: true,
        decoration: InputDecoration(
          hintText: "Search...",
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: const BorderSide(color: Colors.grey),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: const BorderSide(color: Colors.grey),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(25),
            borderSide: const BorderSide(color: Colors.green),
          ),
          // Suffix icon on the right side.
          suffixIcon: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: Colors.grey),
                onPressed: () {
                  setState(() {
                    isSearching = false;
                    searchQuery = "";
                  });
                },
              ),
              const SizedBox(width: 8),
              const Icon(Icons.search, color: Colors.grey),
            ],
          ),
        ),
        onChanged: (query) {
          setState(() {
            searchQuery = query;
          });
        },
        onSubmitted: (_) {
          setState(() {
            isSearching = false;
          });
        },
      ),
    );
  }

  /// Shows the detailed request as a modal bottom sheet.
  void _showRequestDetails(
    BuildContext context, {
    required String id,
    required String name,
    required String requestType,
    required String date,
    required String address,
    required String email,
    required String phone,
    required String why,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext ctx) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.6,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color(0xFF001F3F), // Extremely deep blue
                Color(0xFF007A3D), // Green
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(16),
              topRight: Radius.circular(16),
            ),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Close button in a circle with a green border.
              Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.green, width: 2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      color: Colors.green,
                      size: 20,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Name (large, white).
              Text(
                name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
              // Request type under name in green.
              Text(
                requestType == "new"
                    ? "Request For New Ivend Card"
                    : "Request To Change Ivend Card",
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: Colors.green,
                ),
              ),
              const SizedBox(height: 16),
              // Info fields: Address, Email, Phone, Why.
              _infoField("Address", address, white: true),
              const SizedBox(height: 8),
              _infoField("Email", email, white: true),
              const SizedBox(height: 8),
              _infoField("Phone", phone, white: true),
              const SizedBox(height: 8),
              _infoField("Reason", why, white: true),
              const Spacer(),
              // Action buttons.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      minimumSize: const Size(100, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      _deleteRequest(id);
                      Navigator.pop(context);
                    },
                    child: const Text(
                      "Delete",
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.yellow,
                      minimumSize: const Size(100, 36),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        for (var req in requests) {
                          if (req["id"] == id) {
                            req["isUnread"] = true;
                            break;
                          }
                        }
                      });
                      Navigator.pop(context);
                    },
                    child: const Text(
                      "Mark as unread",
                      style: TextStyle(color: Colors.black),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // Helper widget for info fields.
  Widget _infoField(String title, String value, {bool white = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$title:",
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.green,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            color: white ? Colors.white : Colors.black,
          ),
        ),
      ],
    );
  }
}
