import 'package:firebase_authentication_app/controllers/auth_controller.dart';
import 'package:firebase_authentication_app/screens/login_screen.dart';
import 'package:firebase_authentication_app/screens/profile_screen.dart';
import 'package:firebase_authentication_app/screens/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    Widget buildLoading() {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    switch (authController.authState) {
      case AuthState.initializing:
        return buildLoading();
      case AuthState.authenticated:
        return const ProfileScreen();
      case AuthState.needsVerification:
        return const VerifyEmailScreen();
      case AuthState.unauthenticated:
      case AuthState.authenticating:
        // Show login screen, which has its own loading indicator for the authenticating state
        return const LoginScreen();
      default:
        return const LoginScreen();
    }
  }
}
