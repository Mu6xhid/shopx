import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';

class AuthController {
  final AuthService _authService = AuthService();

  User? get currentUser => _authService.currentUser;

  bool isLoading = false;
  String? errorMessage;

  // Register
  Future<bool> register(String name, String email, String password) async {
    try {
      isLoading = true;
      errorMessage = null;

      final credential = await _authService.register(email.trim(), password);

      final user = credential.user;

      if (user == null) {
        errorMessage = 'Registration failed. Please try again.';
        return false;
      }

      await user.updateDisplayName(name.trim());

      // Send verification email
      await _authService.sendVerificationEmail(user);

      // Sign out until the email is verified
      await _authService.logout();

      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage = _getAuthError(e);
      return false;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      return false;
    } finally {
      isLoading = false;
    }
  }

  // Login
  Future<UserModel?> login(String email, String password) async {
    try {
      isLoading = true;
      errorMessage = null;

      final credential = await _authService.login(email.trim(), password);

      final user = credential.user;

      if (user == null) {
        errorMessage = 'Login failed. Please try again.';
        return null;
      }

      return UserModel.fromFirebase(user);
    } on FirebaseAuthException catch (e) {
      errorMessage = _getAuthError(e);
      return null;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      return null;
    } finally {
      isLoading = false;
    }
  }

  // Logout
  Future<void> logout() async {
    await _authService.logout();
  }

  // Forgot password
  Future<bool> forgotPassword(String email) async {
    try {
      errorMessage = null;

      await _authService.forgotPassword(email);

      return true;
    } on FirebaseAuthException catch (e) {
      errorMessage = _getAuthError(e);
      return false;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      return false;
    }
  }

  // Google Sign-In
  Future<UserModel?> signInWithGoogle() async {
    try {
      isLoading = true;
      errorMessage = null;

      final credential = await _authService.signInWithGoogle();
      final user = credential.user;

      if (user == null) return null;

      return UserModel.fromFirebase(user);
    } on GoogleSignInException catch (e) {
      if (e.code != GoogleSignInExceptionCode.canceled) {
        errorMessage = 'Google sign-in failed. Please try again.';
      }
      return null;
    } on FirebaseAuthException catch (e) {
      errorMessage = _getAuthError(e);
      return null;
    } catch (e) {
      errorMessage = 'Something went wrong. Please try again.';
      return null;
    } finally {
      isLoading = false;
    }
  }

  // Firebase error messages
  String _getAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please sign in.';

      case 'invalid-email':
        return 'Please enter a valid email address.';

      case 'weak-password':
        return 'Your password is too weak. Use at least 6 characters.';

      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';

      case 'email-not-verified':
        return e.message ?? 'Please verify your email before signing in.';

      case 'user-disabled':
        return 'This account has been disabled.';

      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';

      case 'network-request-failed':
        return 'Network error. Check your internet connection.';

      case 'operation-not-allowed':
        return 'This sign-in method is currently disabled.';

      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }
}
