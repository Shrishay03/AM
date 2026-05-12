// lib/screens/auth/auth_wrapper.dart
// Routes to login or dashboard based on auth state

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:provider/provider.dart';
import '../../providers/project_provider.dart';
import 'login_screen.dart';
import '../projects/project_list_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasData && snapshot.data != null) {
          // User is logged in — load local data and sync
          WidgetsBinding.instance.addPostFrameCallback((_) {
            final provider =
                Provider.of<ProjectProvider>(context, listen: false);
            provider.loadLocalProjects();
            provider.syncFromCloud(); // Background sync
          });
          return const ProjectListScreen();
        }

        return const LoginScreen();
      },
    );
  }
}
