import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'admin_dashboard.dart';
import 'app_language.dart';
import 'home_page.dart';

class GoogleAuthHelper {
  static const String _webServerClientId =
      '754414634472-t0qp6kj664qt7qhb4l2bqin5u0mek2gv.apps.googleusercontent.com';
  static Future<void>? _initFuture;

  static Future<void> _ensureInitialized() {
    return _initFuture ??= GoogleSignIn.instance.initialize(
      serverClientId: _webServerClientId,
    );
  }

  /// Signs in with Google via native Google Sign-In on mobile (or popup on web),
  /// syncs the user document in Firestore, and navigates to the next screen.
  static Future<void> signInWithGoogle(BuildContext context) async {
    late final UserCredential userCredential;

    if (kIsWeb) {
      final googleProvider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({'prompt': 'select_account'});
      userCredential =
          await FirebaseAuth.instance.signInWithPopup(googleProvider);
    } else {
      await _ensureInitialized();
      late final GoogleSignInAccount account;
      try {
        account = await GoogleSignIn.instance.authenticate(
          scopeHint: const ['email'],
        );
      } on GoogleSignInException catch (e) {
        if (e.code == GoogleSignInExceptionCode.canceled) {
          return;
        }
        rethrow;
      }

      final String? idToken = account.authentication.idToken;
      final authz = await account.authorizationClient.authorizationForScopes(
        const ['email'],
      );

      if (idToken == null && authz?.accessToken == null) {
        throw FirebaseAuthException(
          code: 'missing-google-auth-token',
          message: 'Could not retrieve Google authentication token.',
        );
      }

      final OAuthCredential credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authz?.accessToken,
      );
      userCredential =
          await FirebaseAuth.instance.signInWithCredential(credential);
    }

    final User? user = userCredential.user;
    if (user == null) return;

    final userDocRef =
        FirebaseFirestore.instance.collection('users').doc(user.uid);
    final existingDoc = await userDocRef.get();

    final Map<String, dynamic> userData = {
      'uid': user.uid,
      'email': user.email ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (!existingDoc.exists) {
      userData['fullName'] = user.displayName?.trim().isNotEmpty == true
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'SmartBite User');
      if (user.photoURL != null && user.photoURL!.isNotEmpty) {
        userData['profilePic'] = user.photoURL;
      }
      userData['createdAt'] = FieldValue.serverTimestamp();
    } else {
      final existing = existingDoc.data();
      if ((existing?['fullName']?.toString().isEmpty ?? true) &&
          (user.displayName?.isNotEmpty ?? false)) {
        userData['fullName'] = user.displayName!.trim();
      }
      if ((existing?['profilePic']?.toString().isEmpty ?? true) &&
          (user.photoURL?.isNotEmpty ?? false)) {
        userData['profilePic'] = user.photoURL;
      }
    }

    await userDocRef.set(userData, SetOptions(merge: true));
    await AppLang.loadSavedLanguage();

    if (!context.mounted) return;

    final email = (user.email ?? '').toLowerCase();
    if (email == 'admin1@gmail.com') {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
      );
    } else {
      if (Navigator.canPop(context)) {
        Navigator.pop(context);
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomePage()),
        );
      }
    }
  }
}
