import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Screens
import 'screens/screen1.dart'; // Onboarding
import 'screens/join_mvt.dart'; // Main
import 'screens/signin.dart'; // SignIn
import 'screens/forgot_password.dart'; // ForgotPasswordScreen
import 'screens/change_password.dart'; // ChangePasswordScreen
import 'screens/change_mail.dart'; // ChangeEmailCombinedPage
import 'screens/reset_mail.dart'; // ResetMailScreen
import 'screens/mail_changed.dart'; // MailChanged
import 'screens/reset_pwd.dart'; // ResetPwd
import 'screens/pwd_changed.dart'; // PwdChanged
import 'screens/ivend_card_setup.dart'; // IvendCardSetup
import 'screens/request_ivend_card.dart'; // RequestIvendCard
import 'screens/personal_info.dart'; // PersonalInfo
import 'screens/acc_created.dart'; // AccountCreated
import 'screens/request_review_screen.dart'; // RequestReviewScreen
import 'screens/home_screen.dart' as user; // HomeScreen
import 'admin/dashboard.dart' as admin; // AdminDashboard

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
        fontFamily: 'TangoSans',
        textTheme: Theme.of(context).textTheme.apply(
              bodyColor: Colors.black,
              displayColor: Colors.black,
            ),
      ),
      initialRoute: '/splash',
      routes: {
        '/splash': (_) => SplashScreen(),
        '/onboarding': (_) => Screen1(),
        '/': (_) => JoinMvt(),
        '/signIn': (_) => SignIn(),
        '/forgotPassword': (_) => ForgotPasswordScreen(),
        '/changePassword': (_) => ChangePasswordScreen(),
        '/changeMail': (_) => ChangeEmailCombinedPage(),
        '/resetEmail': (_) => ResetMailScreen(),
        '/mailChanged': (_) => MailChanged(),
        '/resetPwd': (_) => ResetPwd(),
        '/pwdChanged': (_) => PwdChanged(),
        '/ivendCardSetup': (_) => IvendCardSetup(),
        '/requestIvendCard': (_) => RequestIvendCard(),
        '/personalInfo': (_) =>
            PersonalInfo(cardId: ''), // placeholder; use onGenerateRoute
        '/accountCreated': (_) => AccountCreated(),
        '/home': (_) => user.HomeScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/personalInfo') {
          final args = settings.arguments as Map<String, dynamic>? ?? {};
          return MaterialPageRoute(
            builder: (_) => PersonalInfo(cardId: args['cardId'] ?? ''),
          );
        }
        if (settings.name == '/adminDashboard') {
          final args = settings.arguments as Map<String, dynamic>? ?? {};
          return MaterialPageRoute(
            builder: (_) => admin.AdminDashboard(
              userName: args['userName'] ?? 'Admin',
              userEmail: args['userEmail'] ?? 'admin@ivend.com',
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
    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      seenOnboarding ? '/' : '/onboarding',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/PAGE1.png'),
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}
