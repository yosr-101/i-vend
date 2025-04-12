import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Import your screens
import 'screens/acc_created.dart';
import 'screens/mail_changed.dart';
import 'screens/request_new_card.dart';
import 'screens/request_review_new_card.dart';
import 'screens/screen1.dart'; // Onboarding screen
import 'screens/join_mvt.dart'; // Main app screen
import 'screens/ivend_card_setup.dart';
import 'screens/request_ivend_card.dart';
import 'screens/request_review_screen.dart';
import 'screens/signin.dart';
import 'screens/forgot_password.dart';
// Updated email change screen:
import 'screens/change_mail.dart'; // Contains ChangeEmailCombinedPage
import 'screens/reset_mail.dart';
import 'screens/pwd_changed.dart';
import 'screens/reset_pwd.dart';
import 'screens/personal_info.dart';

// Import the updated Firebase-based ChangePasswordScreen (if used elsewhere)
import 'screens/change_password.dart';

// Import HomeScreen and AdminDashboard with aliases to avoid naming conflicts
import 'screens/home_screen.dart' as user;
import 'admin/dashboard.dart' as admin;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IvendApp',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        // Set your custom font as the default font for the entire app
        fontFamily: 'TangoSans',
        textTheme: Theme.of(context).textTheme.apply(
              bodyColor: Colors.black,
              displayColor: Colors.black,
            ),
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (context) => SplashScreen(),
        '/': (context) => JoinMvt(),
        '/ivendCardSetup': (context) => IvendCardSetup(),
        '/requestIvendCard': (context) => NewRequestIvendCard(),
        '/requestReview': (context) => RequestReviewScreen(),
        '/onboarding': (context) => Screen1(),
        '/accountCreated': (context) => AccountCreated(),
        '/signIn': (context) => SignIn(),
        '/forgotPassword': (context) => ForgotPasswordScreen(),
        '/home': (context) =>
            user.HomeScreen(), // Using alias to avoid conflict
        // Updated route: instead of using a confirmation code page,
        // we now use the combined email change screen.
        '/changeMail': (context) => ChangeEmailCombinedPage(),
        '/resetEmail': (context) => ResetMailScreen(),
        '/mailchanged': (context) => MailChanged(),
        '/pwdchanged': (context) => PwdChanged(),
        '/resetpwd': (context) => ResetPwd(),
        '/requestnewcard': (context) => NewRequestIvendCard(),
        '/newrequestreview': (context) => NewRequestReviewScreen(),
        // Old route for ChangePasswordScreen remains if needed.
        '/changePassword': (context) => ChangePasswordScreen(),
      },
      // Use onGenerateRoute for routes requiring parameters
      onGenerateRoute: (settings) {
        if (settings.name == '/personalInfo') {
          final args = settings.arguments as Map? ?? {};
          String cardId = args['cardId'] ?? '';
          return MaterialPageRoute(
            builder: (context) => PersonalInfo(cardId: cardId),
          );
        }

        // Handle admin dashboard route with parameters
        if (settings.name == '/adminDashboard') {
          final args = settings.arguments as Map? ?? {};
          String userName = args['userName'] ?? 'Admin';
          String userEmail = args['userEmail'] ?? 'admin@ivend.com';
          return MaterialPageRoute(
            builder: (context) => admin.AdminDashboard(
              userName: userName,
              userEmail: userEmail,
            ),
          );
        }
        return null;
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  @override
  _SplashScreenState createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _startSplashScreen();
  }

  Future<void> _startSplashScreen() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool hasSeenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    // Keep splash screen visible for 4 seconds
    await Future.delayed(Duration(seconds: 4));
    if (mounted) {
      Navigator.pushReplacementNamed(
        context,
        hasSeenOnboarding ? '/' : '/onboarding',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
