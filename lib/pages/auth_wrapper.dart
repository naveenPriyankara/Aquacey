// lib/pages/auth_wrapper.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:kkk/pages/login.dart'; // Your login page
import 'package:kkk/pages/shop_page.dart';
import 'package:kkk/pages/start.dart'; // Your main page after login

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show loading while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF6B4CE6),
              ),
            ),
          );
        }
        
        // If user is logged in, go to main page
        if (snapshot.hasData) {
          return const ShopPage();
        }
        
        // If user is not logged in, go to start page
        return const Start();
      },
    );
  }
}