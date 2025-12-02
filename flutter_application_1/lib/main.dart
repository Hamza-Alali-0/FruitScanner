import 'package:flutter/material.dart';
import 'SignIn.dart';
import 'SignUp.dart';
import 'home.dart';
import 'vocalrecognition.dart';
import 'onboarding.dart';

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
      },
      initialRoute: '/onboarding',
    );
  }
}
