import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/screen1.dart';   // Onboarding screens
import 'screens/join_mvt.dart';  // Main app screen

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({Key? key}) : super(key: key);
  
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Splash Screen with Onboarding',
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);
  
  @override
  _SplashScreenState createState() => _SplashScreenState();
}
  
class _SplashScreenState extends State<SplashScreen> {
  bool? hasSeenOnboarding;

  @override
  void initState() {
    super.initState();
    // Check onboarding status and then start the timer.
    _checkOnboardingStatus();
  }
  
  Future<void> _checkOnboardingStatus() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    Timer(const Duration(seconds: 3), _navigate);
  }
  
  void _navigate() {
    if (hasSeenOnboarding == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const JoinMvt()),
      );
    } else {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const Screen1()),
      );
    }
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Display your splash screen background image
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/PAGE1.png'),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
