import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:async';
import 'package:permission_handler/permission_handler.dart';

class CheckMachinesPage extends StatefulWidget {
  final String userName;
  final String userEmail;

  const CheckMachinesPage({
    Key? key,
    required this.userName,
    required this.userEmail,
  }) : super(key: key);

  @override
  State<CheckMachinesPage> createState() => _CheckMachinesPageState();
}

class _CheckMachinesPageState extends State<CheckMachinesPage> {
  final DatabaseReference _databaseRef = FirebaseDatabase.instance.ref();
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Map<String, dynamic> machinesData = {};
  bool isLoading = true;
  final Set<String> _alertedMachines = {};
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _checkAdmin();
    _fetchMachinesData();
  }

  Future<void> _initializeNotifications() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    final initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _notificationsPlugin.initialize(initSettings);

    final status = await Permission.notification.request();
    if (!status.isGranted) {
      debugPrint("Notification permission denied: $status");
    }
  }

  Future<void> _checkAdmin() async {
    final adminRef = FirebaseDatabase.instance.ref().child('admin/mail');
    final snap = await adminRef.get();
    if (snap.exists && snap.value == widget.userEmail) {
      setState(() => _isAdmin = true);
    }
  }

  Future<void> _fetchMachinesData() async {
    _databaseRef.child('Machines').onValue.listen((event) {
      final raw = event.snapshot.value as Map<dynamic, dynamic>?;
      if (raw == null) {
        if (mounted)
          setState(() {
            machinesData = {};
            isLoading = false;
          });
        return;
      }
      final data = <String, dynamic>{};
      raw.forEach((k, v) => data[k.toString()] = v);

      if (_isAdmin) {
        data.forEach((machineId, machineData) {
          final cap = machineData['capacity'] as Map<dynamic, dynamic>?;
          if (cap != null) {
            final maxBottles = cap['Maxcapbott'] ?? 1;
            final curBottles = cap['bottcap'] ?? 0;
            final maxCans = cap['Maxcapcans'] ?? 1;
            final curCans = cap['canscap'] ?? 0;
            final maxTrash = cap['maxTrash'] ?? 1;
            final curTrash = cap['trashCap'] ?? 0;
            final bottleRatio = maxBottles > 0 ? curBottles / maxBottles : 0;
            final cansRatio = maxCans > 0 ? curCans / maxCans : 0;
            final trashRatio = maxTrash > 0 ? curTrash / maxTrash : 0;
            if ((bottleRatio >= 0.9 || cansRatio >= 0.9 || trashRatio >= 0.9) &&
                !_alertedMachines.contains(machineId)) {
              _alertedMachines.add(machineId);
              _showMachineAlert(machineId);
            }
          }
        });
      }

      if (mounted)
        setState(() {
          machinesData = data;
          isLoading = false;
        });
    }, onError: (_) {
      if (mounted) setState(() => isLoading = false);
    });
  }

  Future<void> _showMachineAlert(String machineId) async {
    const androidDetails = AndroidNotificationDetails(
      'machine_alerts',
      'Machine Alerts',
      channelDescription: 'Alerts when machines exceed 90% capacity',
      importance: Importance.high,
      priority: Priority.high,
    );
    const notifDetails = NotificationDetails(android: androidDetails);
    await _notificationsPlugin.show(
      machineId.hashCode,
      'Machine Almost Full',
      'Machine $machineId is at least 90% full.',
      notifDetails,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/M.png'),
                fit: BoxFit.cover,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Ivend Machines",
                      style: TextStyle(
                        fontSize: 32,
                        fontFamily: 'Bethany',
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : machinesData.isEmpty
                            ? const Center(
                                child: Padding(
                                  padding: EdgeInsets.all(20.0),
                                  child: Text(
                                    "No machines available",
                                    style: TextStyle(fontSize: 18),
                                  ),
                                ),
                              )
                            : Column(
                                children: [
                                  ...machinesData.entries.map(
                                      (e) => _buildMachineCard(e.key, e.value)),
                                  const SizedBox(height: 24),
                                  if (_isAdmin)
                                    InkWell(
                                      onTap: () =>
                                          _showAddMachineDialog(context),
                                      child: DottedBorder(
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
                                    ),
                                ],
                              ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMachineCard(String machineId, dynamic machineData) {
    try {
      final Map<dynamic, dynamic> rawCapacity =
          machineData['capacity'] as Map<dynamic, dynamic>;
      Map<String, dynamic> capacityData = {};
      rawCapacity.forEach((key, value) {
        capacityData[key.toString()] = value;
      });

      final Map<dynamic, dynamic> rawStock =
          machineData['stock'] as Map<dynamic, dynamic>;
      Map<String, dynamic> stockData = {};
      rawStock.forEach((key, value) {
        stockData[key.toString()] = value;
      });

      final int maxCapBottles = capacityData['Maxcapbott'] ?? 1;
      final int maxCapCans = capacityData['Maxcapcans'] ?? 1;
      final int maxCapTrash = capacityData['maxTrash'] ?? 1;
      final int currentBottles = capacityData['bottcap'] ?? 0;
      final int currentCans = capacityData['canscap'] ?? 0;
      final int currentTrash = capacityData['trashCap'] ?? 0;

      final double bottlesValue =
          maxCapBottles > 0 ? currentBottles / maxCapBottles : 0;
      final double cansValue = maxCapCans > 0 ? currentCans / maxCapCans : 0;
      final double trashValue =
          maxCapTrash > 0 ? currentTrash / maxCapTrash : 0;

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  machineId,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Color.fromARGB(255, 22, 10, 50),
                  ),
                ),
                if (_isAdmin) ...[
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: () =>
                        _showResetCapacityConfirmation(context, machineId),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () =>
                        _showEditStockDialog(context, machineId, stockData),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () =>
                        _showDeleteConfirmation(context, machineId),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              "RVM Capacity Now",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _CapacityBar(
                  label: "Bottles ($currentBottles/$maxCapBottles)",
                  value: bottlesValue,
                  isCritical: currentBottles >= maxCapBottles,
                ),
                const SizedBox(height: 12),
                _CapacityBar(
                  label: "Cans ($currentCans/$maxCapCans)",
                  value: cansValue,
                  isCritical: currentCans >= maxCapCans,
                ),
                const SizedBox(height: 12),
                _CapacityBar(
                  label: "Trash ($currentTrash/$maxCapTrash)",
                  value: trashValue,
                  isCritical: currentTrash >= maxCapTrash,
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "VM Products Availability",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              alignment: WrapAlignment.start,
              children: stockData.entries.map((product) {
                final Map<dynamic, dynamic> rawProductData =
                    product.value as Map<dynamic, dynamic>;
                Map<String, dynamic> productData = {};
                rawProductData.forEach((key, value) {
                  productData[key.toString()] = value;
                });

                final int maxCapacity = productData['MaxCap'] ?? 20;
                final int currentStock = productData['product_stock'] ?? 0;
                final String productName =
                    productData['product_name'] ?? 'Product';

                return _ProductAvailability(
                  productLabel: productName,
                  currentValue: currentStock,
                  maxValue: maxCapacity,
                );
              }).toList(),
            ),
          ],
        ),
      );
    } catch (e) {
      print('Error building machine card for $machineId: $e');
      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey[300],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text("Error loading data for $machineId: $e"),
      );
    }
  }

  void _showDeleteConfirmation(BuildContext context, String machineId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Delete Machine"),
          content: Text("Are you sure you want to delete $machineId?"),
          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child: const Text("Delete", style: TextStyle(color: Colors.red)),
              onPressed: () {
                _deleteMachine(machineId);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteMachine(String machineId) async {
    try {
      await _databaseRef.child('Machines').child(machineId).remove();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Machine $machineId deleted successfully")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error deleting machine: $e")),
      );
    }
  }

  void _showResetCapacityConfirmation(BuildContext context, String machineId) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Reset Capacity"),
          content: Text(
              "Are you sure you want to reset the capacity for $machineId? This will set bottles, cans, and trash to 0."),
          actions: [
            TextButton(
              child: const Text("Cancel"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              child:
                  const Text("Reset", style: TextStyle(color: Colors.orange)),
              onPressed: () {
                _resetCapacity(machineId);
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  Future<void> _resetCapacity(String machineId) async {
    try {
      await _databaseRef
          .child('Machines')
          .child(machineId)
          .child('capacity')
          .update({
        'bottcap': 0,
        'canscap': 0,
        'trashCap': 0,
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Capacity reset for $machineId")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error resetting capacity: $e")),
      );
    }
  }

  void _showEditStockDialog(
      BuildContext context, String machineId, Map<String, dynamic> stockData) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return EditStockDialog(
          machineId: machineId,
          stockData: stockData,
          databaseRef: _databaseRef,
        );
      },
    );
  }

  void _showAddMachineDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    String machineId = '';
    int maxBottleCap = 10;
    int maxCansCap = 10;
    int maxTrashCap = 10;
    List<ProductInfo> products = [ProductInfo()];

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text("Add New Machine"),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        decoration:
                            const InputDecoration(labelText: "Machine ID"),
                        validator: (value) =>
                            value!.isEmpty ? "Enter machine ID" : null,
                        onChanged: (value) => machineId = value,
                      ),
                      const SizedBox(height: 10),
                      const Text("Capacity Settings",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              decoration: const InputDecoration(
                                  labelText: "Max Bottles"),
                              keyboardType: TextInputType.number,
                              initialValue: "10",
                              validator: (value) =>
                                  value!.isEmpty ? "Required" : null,
                              onChanged: (value) =>
                                  maxBottleCap = int.tryParse(value) ?? 10,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              decoration:
                                  const InputDecoration(labelText: "Max Cans"),
                              keyboardType: TextInputType.number,
                              initialValue: "10",
                              validator: (value) =>
                                  value!.isEmpty ? "Required" : null,
                              onChanged: (value) =>
                                  maxCansCap = int.tryParse(value) ?? 10,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        decoration: const InputDecoration(
                            labelText: "Max Trash Capacity"),
                        keyboardType: TextInputType.number,
                        initialValue: "10",
                        validator: (value) =>
                            value!.isEmpty ? "Required" : null,
                        onChanged: (value) =>
                            maxTrashCap = int.tryParse(value) ?? 10,
                      ),
                      const SizedBox(height: 20),
                      const Text("Products",
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      ...List.generate(
                        products.length,
                        (index) => Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    decoration: InputDecoration(
                                        labelText: "Product ${index + 1} Name"),
                                    validator: (value) =>
                                        value!.isEmpty ? "Required" : null,
                                    onChanged: (value) =>
                                        products[index].name = value,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: TextFormField(
                                    decoration: const InputDecoration(
                                        labelText: "Cost"),
                                    keyboardType: TextInputType.number,
                                    initialValue: "100",
                                    validator: (value) =>
                                        value!.isEmpty ? "Required" : null,
                                    onChanged: (value) => products[index].cost =
                                        int.tryParse(value) ?? 100,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: TextFormField(
                                    decoration: const InputDecoration(
                                        labelText: "Max Capacity"),
                                    keyboardType: TextInputType.number,
                                    initialValue: "20",
                                    validator: (value) =>
                                        value!.isEmpty ? "Required" : null,
                                    onChanged: (value) =>
                                        products[index].maxCapacity =
                                            int.tryParse(value) ?? 20,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            if (index > 0)
                              TextButton.icon(
                                icon: const Icon(Icons.remove_circle,
                                    color: Colors.red),
                                label: const Text("Remove Product"),
                                onPressed: () {
                                  setState(() {
                                    products.removeAt(index);
                                  });
                                },
                              ),
                            const Divider(),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.add_circle, color: Colors.green),
                        label: const Text("Add Product"),
                        onPressed: () {
                          setState(() {
                            products.add(ProductInfo());
                          });
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  child: const Text("Cancel"),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                TextButton(
                  child:
                      const Text("Add", style: TextStyle(color: Colors.green)),
                  onPressed: () {
                    if (formKey.currentState!.validate()) {
                      _addNewMachine(machineId, maxBottleCap, maxCansCap,
                          maxTrashCap, products);
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _addNewMachine(String machineId, int maxBottleCap,
      int maxCansCap, int maxTrashCap, List<ProductInfo> products) async {
    try {
      Map<String, dynamic> machineData = {
        'capacity': {
          'Maxcapbott': maxBottleCap,
          'Maxcapcans': maxCansCap,
          'maxTrash': maxTrashCap,
          'bottcap': 0,
          'canscap': 0,
          'trashCap': 0
        },
        'stock': {}
      };

      for (int i = 0; i < products.length; i++) {
        final product = products[i];
        final productId = 'PR${(i + 1).toString().padLeft(2, '0')}';
        machineData['stock'][productId] = {
          'Cost': product.cost,
          'MaxCap': product.maxCapacity,
          'product_name': product.name,
          'product_stock': 0
        };
      }

      await _databaseRef.child('Machines').child(machineId).set(machineData);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Machine $machineId added successfully")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error adding machine: $e")),
      );
    }
  }
}

class ProductInfo {
  String name = '';
  int cost = 100;
  int maxCapacity = 20;
  int stock = 0;
}

class _CapacityBar extends StatelessWidget {
  final String label;
  final double value;
  final bool isCritical;

  const _CapacityBar({
    Key? key,
    required this.label,
    required this.value,
    this.isCritical = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final clampedValue = value.clamp(0.0, 1.0);

    List<Color> barColors;
    if (isCritical) {
      barColors = [Colors.red];
    } else if (clampedValue > 0.8) {
      barColors = [
        const Color(0xFF00C853),
        Color.fromARGB(255, 183, 255, 0),
        Color.fromARGB(255, 255, 148, 34)
      ];
    } else if (clampedValue > 0.5) {
      barColors = [const Color(0xFF00C853), const Color(0xFFFFFF00)];
    } else {
      barColors = [const Color(0xFF00C853)];
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: isCritical ? Colors.red : Colors.black,
          ),
        ),
        const SizedBox(height: 6),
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
                        colors: barColors,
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
    final bool isLow = currentValue <= (maxValue * 0.2);
    final bool isEmpty = currentValue == 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      margin: const EdgeInsets.only(right: 8, bottom: 8),
      decoration: BoxDecoration(
        color: isEmpty
            ? Colors.red.withOpacity(0.1)
            : isLow
                ? Colors.orange.withOpacity(0.1)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isEmpty
              ? Colors.red
              : isLow
                  ? Colors.orange
                  : Colors.transparent,
          width: 1,
        ),
      ),
      child: Column(
        children: [
          Text(
            "$currentValue/$maxValue",
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: isEmpty
                  ? Colors.red
                  : isLow
                      ? Colors.orange
                      : Colors.black,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            productLabel,
            style: TextStyle(
              fontSize: 14,
              color: isEmpty
                  ? Colors.red.withOpacity(0.8)
                  : isLow
                      ? Colors.orange.withOpacity(0.8)
                      : Colors.black54,
            ),
          ),
        ],
      ),
    );
  }
}

class EditStockDialog extends StatefulWidget {
  final String machineId;
  final Map<String, dynamic> stockData;
  final DatabaseReference databaseRef;

  const EditStockDialog({
    Key? key,
    required this.machineId,
    required this.stockData,
    required this.databaseRef,
  }) : super(key: key);

  @override
  _EditStockDialogState createState() => _EditStockDialogState();
}

class _EditStockDialogState extends State<EditStockDialog> {
  late Map<String, TextEditingController> controllers;

  @override
  void initState() {
    super.initState();
    controllers = {};
    widget.stockData.forEach((productId, product) {
      controllers[productId] =
          TextEditingController(text: product['product_stock'].toString());
    });
  }

  @override
  void dispose() {
    controllers.values.forEach((controller) => controller.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text("Edit Stock for ${widget.machineId}"),
      content: SingleChildScrollView(
        child: Column(
          children: widget.stockData.entries.map((entry) {
            final String productId = entry.key;
            final Map<String, dynamic> product = entry.value;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(product['product_name'] ?? 'Product'),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 100,
                    child: TextFormField(
                      controller: controllers[productId],
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
      actions: [
        TextButton(
          child: const Text("Cancel"),
          onPressed: () => Navigator.of(context).pop(),
        ),
        TextButton(
          child: const Text("Save"),
          onPressed: () async {
            final Map<String, int> newStocks = {};
            controllers.forEach((productId, controller) {
              newStocks[productId] = int.tryParse(controller.text) ?? 0;
            });
            final Map<String, dynamic> updates = {};
            newStocks.forEach((productId, newStock) {
              updates['stock/$productId/product_stock'] = newStock;
            });
            try {
              await widget.databaseRef
                  .child('Machines')
                  .child(widget.machineId)
                  .update(updates);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                    content: Text("Stock updated for ${widget.machineId}")),
              );
              Navigator.of(context).pop();
            } catch (e) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Error updating stock: $e")),
              );
            }
          },
        ),
      ],
    );
  }
}
