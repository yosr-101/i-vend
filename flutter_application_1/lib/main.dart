import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// Screens
import 'screens/screen1.dart';
import 'screens/join_mvt.dart';
import 'screens/signin.dart';
import 'screens/forgot_password.dart';
import 'screens/change_password.dart';
import 'screens/change_mail.dart';
import 'screens/reset_mail.dart';
import 'screens/mail_changed.dart';
import 'screens/reset_pwd.dart';
import 'screens/pwd_changed.dart';
import 'screens/ivend_card_setup.dart';
import 'screens/request_ivend_card.dart';
import 'screens/personal_info.dart';
import 'screens/acc_created.dart';
import 'screens/request_review_screen.dart';
import 'screens/home_screen.dart' as user;
import 'admin/dashboard.dart' as admin;
import 'admin/change_user_card.dart';

/// Global notifications plugin instance
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // Initialize local notifications
  const AndroidInitializationSettings androidInit =
      AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initSettings =
      InitializationSettings(android: androidInit);
  await flutterLocalNotificationsPlugin.initialize(initSettings);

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
        '/personalInfo': (_) => PersonalInfo(cardId: ''),
        '/accountCreated': (_) => AccountCreated(),
        '/home': (_) => user.HomeScreen(),
        '/changeUserCard': (_) =>
            ChangeUserCardPage(userName: '', userEmail: ''),
        '/newrequestreview': (_) => RequestReviewScreen(),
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
        if (settings.name == '/changeUserCard') {
          final args = settings.arguments as Map<String, dynamic>? ?? {};
          return MaterialPageRoute(
            builder: (_) => ChangeUserCardPage(
              userName: args['userName'] ?? '',
              userEmail: args['userEmail'] ?? '',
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
  final DatabaseReference _adminRef =
      FirebaseDatabase.instance.ref().child('admin');

  @override
  void initState() {
    super.initState();
    _startSplashScreen();
  }

  Future<void> _startSplashScreen() async {
    await Future.delayed(const Duration(seconds: 4));
    if (!mounted) return;

    final User? currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser?.email != null) {
      // Check admin node
      final DataSnapshot snap = await _adminRef.child('mail').get();
      final bool isAdmin = snap.exists && snap.value == currentUser!.email;

      if (isAdmin) {
        Navigator.pushReplacementNamed(
          context,
          '/adminDashboard',
          arguments: {
            'userName': 'Admin',
            'userEmail': currentUser.email!,
          },
        );
        return;
      } else {
        Navigator.pushReplacementNamed(context, '/home');
        return;
      }
    }

    // Not signed in ▶︎ onboarding flow
    final prefs = await SharedPreferences.getInstance();
    final seenOnboarding = prefs.getBool('hasSeenOnboarding') ?? false;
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
