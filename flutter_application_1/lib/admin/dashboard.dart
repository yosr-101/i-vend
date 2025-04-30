import 'package:flutter/material.dart';
import 'package:flutter_application_1/admin/check_machines.dart';
import 'package:flutter_application_1/admin/review_request.dart';
import 'package:flutter_application_1/admin/change_user_card.dart';
import 'package:flutter_application_1/admin/add_card.dart'; // <-- Import AddCardPage
import 'package:firebase_auth/firebase_auth.dart';

class AdminDashboard extends StatelessWidget {
  final String userName;
  final String userEmail;

  const AdminDashboard({
    Key? key,
    required this.userName,
    required this.userEmail,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background image
          Positioned.fill(
            child: Image.asset(
              'assets/images/dashbg.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top bar with greeting and logout icon
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Hi $userName",
                        style: const TextStyle(
                          fontFamily: 'Bethany',
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout, color: Colors.black),
                        onPressed: () async {
                          await FirebaseAuth.instance.signOut();
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/signIn',
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Expanded(
                    child: ListView(
                      children: [
                        // Dash1: Check Machines
                        _buildDashboardTile(
                          context,
                          imagePath: 'assets/images/dash1.png',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => CheckMachinesPage(
                                  userName: userName,
                                  userEmail: 'admin@ivend.com',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Dash2: Review Requests
                        _buildDashboardTile(
                          context,
                          imagePath: 'assets/images/dash2.png',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ReviewRequestPage(
                                  userName: userName,
                                  userEmail: userEmail,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Dash3: Change User Card
                        _buildDashboardTile(
                          context,
                          imagePath: 'assets/images/dash3.png',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChangeUserCardPage(
                                  userName: userName,
                                  userEmail: userEmail,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 16),

                        // Dash4: Add Card
                        _buildDashboardTile(
                          context,
                          imagePath: 'assets/images/dash4.png',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AddCardPage(
                                  userName: userName,
                                  userEmail: userEmail,
                                ),
                              ),
                            );
                          },
                        ),
                      ],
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

  Widget _buildDashboardTile(
    BuildContext context, {
    required String imagePath,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            imagePath,
            height: 150,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
