import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'firebase_options.dart';
import 'authentication/SignIn.dart';
import 'authentication/SignUp.dart';
import 'home/home.dart';
import 'vocalrecognition.dart';
import 'onboarding/onboarding.dart';
import 'onboarding/welcome_screen.dart';
import 'ANNCNN/ann_screen.dart';
import 'ANNCNN/cnn_screen.dart';
import 'home/profile_screen.dart';
import 'ANNCNN/history_screen.dart';
import 'stock_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load .env file to avoid NotInitializedError when accessing dotenv.env
  try {
    await dotenv.load(fileName: '.env');
  } catch (e) {
    // If .env doesn't exist or fails to load, log but don't crash
    // ignore: avoid_print
    print('Warning: .env file not loaded: $e');
  }

  Object? firebaseInitError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    firebaseInitError = e;
  }

  runApp(MyApp(firebaseInitError: firebaseInitError));
}

class MyApp extends StatelessWidget {
  final Object? firebaseInitError;

  const MyApp({super.key, this.firebaseInitError});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Lensify',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
      ),
      home: firebaseInitError == null
          ? const AppInitializer()
          : FirebaseInitErrorScreen(error: firebaseInitError),
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/welcome': (context) => const WelcomeScreen(),
        '/signin': (context) => const SignInScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => HomeScreen(),
        '/vocalrecognition': (context) => const VocalRecognitionScreen(),
        '/ann': (context) => const ANNScreen(),
        '/cnn': (context) => const CNNScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/history': (context) => const HistoryScreen(),
        '/stock': (context) => const StockScreen(),
      },
    );
  }
}

// Smart routing: checks onboarding completion and auth state
class AppInitializer extends StatelessWidget {
  const AppInitializer({super.key});

  Future<String> _determineInitialRoute() async {
    final prefs = await SharedPreferences.getInstance();
    final hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;

    // If onboarding not seen, show it
    if (!hasSeenOnboarding) {
      return '/onboarding';
    }

    // Check if user is logged in
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      return '/home';
    }

    // Otherwise show welcome screen
    return '/welcome';
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _determineInitialRoute(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Colors.white,
            body: Center(child: CircularProgressIndicator(color: Colors.black)),
          );
        }

        final route = snapshot.data ?? '/onboarding';
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushReplacementNamed(context, route);
        });

        return const Scaffold(
          backgroundColor: Colors.white,
          body: Center(child: CircularProgressIndicator(color: Colors.black)),
        );
      },
    );
  }
}

class FirebaseInitErrorScreen extends StatelessWidget {
  final Object? error;

  const FirebaseInitErrorScreen({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Firebase non configuré',
          style: TextStyle(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "L’application ne peut pas initialiser Firebase."
              "\n\nPour que SignIn/SignUp/Profile fonctionnent, ajoutez la configuration Firebase (Android/Web).",
              style: TextStyle(fontSize: 14, color: Colors.black87),
            ),
            const SizedBox(height: 16),
            const Text(
              'Étapes rapides:',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "1) Installez FlutterFire CLI puis exécutez: flutterfire configure\n"
              "2) Vérifiez que android/app/google-services.json existe\n"
              "3) Sur Web, assurez-vous que la config est générée (firebase_options.dart)\n",
              style: TextStyle(
                fontSize: 13,
                color: Colors.black54,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Erreur:',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: Text(
                  error?.toString() ?? 'Unknown error',
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
