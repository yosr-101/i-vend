import 'dart:ui';
import 'package:firebase_auth/firebase_auth.dart';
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
  // Filter: 0 = New Card, 1 = Change Card, null = All
  int? selectedFilter;

  // Search state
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
    _fetchRequests();
  }

  // Fetch requests from Firebase
  Future<void> _fetchRequests() async {
    setState(() {
      isLoading = true;
    });

    try {
      DatabaseEvent event = await _database.child('requests').once();
      if (event.snapshot.exists) {
        Map<dynamic, dynamic> requestsData =
            event.snapshot.value as Map<dynamic, dynamic>;
        List<Map<String, dynamic>> fetchedRequests = [];

        requestsData.forEach((key, value) {
          Map<String, dynamic> request = {
            "id": key,
            "name": _getNameFromEmail(value['email'] ?? "Unknown"),
            "requestType":
                value['type'] == "request a new ivend card" ? "new" : "change",
            "date": _getCurrentDate(),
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

  // Extract name from email
  String _getNameFromEmail(String email) {
    if (email.isEmpty) return "Unknown";
    return email
        .split('@')[0]
        .split('.')
        .map((e) => e.isNotEmpty ? e[0].toUpperCase() + e.substring(1) : "")
        .join(" ");
  }

  // Get current date
  String _getCurrentDate() {
    DateTime now = DateTime.now();
    return "${now.day} Mars ${now.year}";
  }

  // Delete a request from Firebase
  Future<void> _deleteRequest(String requestId) async {
    try {
      await _database.child('requests').child(requestId).remove();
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
    List<Map<String, dynamic>> filteredRequests = requests.where((req) {
      if (selectedFilter == 0 && req["requestType"] != "new") return false;
      if (selectedFilter == 1 && req["requestType"] != "change") return false;
      return searchQuery.isEmpty ||
          req["name"]
              .toString()
              .toLowerCase()
              .contains(searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      /*appBar: AppBar(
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
      ),*/
      body: Stack(
        children: [
          // Background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/CR.png',
              fit: BoxFit.cover,
            ),
          ),
          // Main content
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                   // Top bar with greeting and logout icon
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Hi ${widget.userName}",
                          style: const TextStyle(
                            fontFamily: 'Bethany',
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.black,
                          ),
                        ),
                        /*IconButton(
                          icon: const Icon(Icons.logout, color: Colors.black),
                          onPressed: () async {
                            await FirebaseAuth.instance.signOut();
                            Navigator.pushNamedAndRemoveUntil(
                              context,
                              '/signIn',
                              (route) => false,
                            );
                          },
                        ),*/
                      ],
                    ),
                    const SizedBox(height: 16),
                  isSearching ? _buildSearchField() : _buildHeaderRow(),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(60, 28),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          foregroundColor:
                              selectedFilter == 0 ? Colors.white : Colors.black,
                          backgroundColor: selectedFilter == 0
                              ? Colors.green
                              : Colors.transparent,
                          textStyle: const TextStyle(fontSize: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          side: const BorderSide(color: Colors.grey),
                        ),
                        onPressed: () {
                          setState(() {
                            selectedFilter = selectedFilter == 0 ? null : 0;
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
                          backgroundColor: selectedFilter == 1
                              ? Colors.green
                              : Colors.transparent,
                          textStyle: const TextStyle(fontSize: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(4),
                          ),
                          side: const BorderSide(color: Colors.grey),
                        ),
                        onPressed: () {
                          setState(() {
                            selectedFilter = selectedFilter == 1 ? null : 1;
                          });
                        },
                        child: const Text("Change Card Req"),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh),
                        onPressed: _fetchRequests,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: isLoading
                        ? const Center(
                            child:
                                CircularProgressIndicator(color: Colors.green))
                        : filteredRequests.isEmpty
                            ? const Center(child: Text("No requests found"))
                            : ListView.builder(
                                itemCount: filteredRequests.length,
                                itemBuilder: (context, index) {
                                  Map<String, dynamic> request =
                                      filteredRequests[index];
                                  return GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        request["isUnread"] = false;
                                      });
                                      _showRequestDetails(
                                        context,
                                        id: request["id"] ?? "",
                                        name: request["name"] ?? "",
                                        requestType:
                                            request["requestType"] ?? "",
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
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
                                                  decoration:
                                                      const BoxDecoration(
                                                    color: Colors.yellow,
                                                    shape: BoxShape.circle,
                                                  ),
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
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
                                                      padding: const EdgeInsets
                                                          .symmetric(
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
                                                          fontWeight:
                                                              FontWeight.w600,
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
          ),
        ],
      ),
    );
  }

  // Header row with "Requests" title and search icon
  Widget _buildHeaderRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          "Requests",
          style: TextStyle(
              fontSize: 32, fontFamily: 'Bethany', fontWeight: FontWeight.bold),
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

  // Search text field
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

  // Show request details in a modal bottom sheet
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
              colors: [Color(0xFF001F3F), Color(0xFF007A3D)],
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
              Text(
                name,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 8),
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
              _infoField("Address", address, white: true),
              const SizedBox(height: 8),
              _infoField("Email", email, white: true),
              const SizedBox(height: 8),
              _infoField("Phone", phone, white: true),
              const SizedBox(height: 8),
              _infoField("Reason", why, white: true),
              const Spacer(),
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

  // Helper widget for info fields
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
