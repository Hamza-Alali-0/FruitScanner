import 'package:flutter/material.dart';
import 'authentication/SignIn.dart';
import 'authentication/SignUp.dart';
import 'home.dart';
import 'vocalrecognition.dart';
import 'onboarding.dart';
import 'ANNCNN/ann_screen.dart';
import 'cnn_screen.dart';
import 'profile_screen.dart';
import 'history_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Application de classification ',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.black),
      ),
      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/signin': (context) => const SignInScreen(),
        '/signup': (context) => const SignUpScreen(),
        '/home': (context) => HomeScreen(),
        '/vocalrecognition': (context) => const VocalRecognitionScreen(),
        '/ann': (context) => const ANNScreen(),
        '/cnn': (context) => const CNNScreen(),
        '/profile': (context) => const ProfileScreen(),
        '/history': (context) => const HistoryScreen(),
      },
      initialRoute: '/onboarding',
    );
  }
}
