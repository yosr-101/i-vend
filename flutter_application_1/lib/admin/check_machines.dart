import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart'; // Import the package for dotted borders
import 'param_admin.dart'; // Import your admin page

class CheckMachinesPage extends StatelessWidget {
  final String userName;
  final String userEmail;

  const CheckMachinesPage({Key? key, required this.userName, required this.userEmail}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Dummy data for demonstration; replace with Firebase or any dynamic data.
    final String machineLocation = "Mahdia 01";
    final double bottlesValue = 0.55; // 55% capacity
    final double cansValue = 0.30;    // 30% capacity
    final int product1 = 11;
    final int product2 = 0;
    final int product3 = 5;
    final int maxCapacity = 20;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        //automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          "Hi $userName",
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
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Title: Ivend Machines
              const Text(
                "Ivend Machines",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  
                ),
              ),
              const SizedBox(height: 16),
              // Grey box with rounded corners that holds all inner content.
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Machine location from Firebase (dummy value here)
                    Text(
                      machineLocation,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // RVM Capacity Now label
                    const Text(
                      "RVM Capacity Now",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Row for Bottles and Cans bars
                    Row(
                      children: [
                        Expanded(
                          child: _CapacityBar(
                            label: "Bottles",
                            value: bottlesValue,
                            gradientColors: const [
                              Color(0xFF00C853), // green
                              Color(0xFFFFFF00), // yellow
                              Color(0xFFFF5722), // orange
                              //Color.fromARGB(255, 252, 27, 27), // red
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _CapacityBar(
                            label: "Cans",
                            value: cansValue,
                            gradientColors: const [
                              Color(0xFF00C853), // green
                              Color(0xFFFFFF00), // yellow
                              //Color(0xFFFF5722), // orange
                              //Color.fromARGB(255, 252, 27, 27), // red
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // VM Products Availability label
                    const Text(
                      "VM Products Availability",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Row for product availabilities
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _ProductAvailability(
                          productLabel: "Product 1",
                          currentValue: product1,
                          maxValue: maxCapacity,
                        ),
                        _ProductAvailability(
                          productLabel: "Product 2",
                          currentValue: product2,
                          maxValue: maxCapacity,
                        ),
                        _ProductAvailability(
                          productLabel: "Product 3",
                          currentValue: product3,
                          maxValue: maxCapacity,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // Plus box with dotted border and full available width.
              DottedBorder(
                color: Colors.grey,
                strokeWidth: 2,
                dashPattern: const [6, 3],
                borderType: BorderType.RRect,
                radius: const Radius.circular(12),
                child: Container(
                  height: 100,
                  width: double.infinity,
                  alignment: Alignment.center,
                  child: const Text(
                    "+",
                    style: TextStyle(
                      fontSize: 36,
                      color: Colors.grey,
                    ),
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

/// A widget to display a horizontal capacity bar with a gradient fill.
class _CapacityBar extends StatelessWidget {
  final String label;
  final double value; // Value between 0.0 and 1.0 representing the percentage fill.
  final List<Color> gradientColors;

  const _CapacityBar({
    Key? key,
    required this.label,
    required this.value,
    required this.gradientColors,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final clampedValue = value.clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Bar label (Bottles or Cans)
        Text(
          label,
          style: const TextStyle(fontSize: 14, color: Colors.black),
        ),
        const SizedBox(height: 6),
        // Simulated progress bar
        Container(
          height: 12,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(6),
          ),
          child: Stack(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final barWidth = constraints.maxWidth * clampedValue;
                  return Container(
                    width: barWidth,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: gradientColors,
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A widget that displays product availability like “11/20” with a product label underneath.
class _ProductAvailability extends StatelessWidget {
  final String productLabel;
  final int currentValue;
  final int maxValue;

  const _ProductAvailability({
    Key? key,
    required this.productLabel,
    required this.currentValue,
    required this.maxValue,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          "$currentValue/$maxValue",
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          productLabel,
          style: const TextStyle(fontSize: 14, color: Colors.black54),
        ),
      ],
    );
  }
}
