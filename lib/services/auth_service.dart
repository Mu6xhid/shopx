import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static Future<void>? _googleSignInInitialization;

  Future<void> _initializeGoogleSignIn() async {
    _googleSignInInitialization ??= _googleSignIn.initialize();
    await _googleSignInInitialization;
  }

  // Register user
  Future<UserCredential> register(String email, String password) async {
    return await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  // Send verification email
  Future<void> sendVerificationEmail(User user) async {
    await user.sendEmailVerification();
  }

  // Login only if email is verified
  Future<UserCredential> login(String email, String password) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Unable to find this account.',
      );
    }

    await user.reload();

    final refreshedUser = _auth.currentUser;

    if (refreshedUser == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Unable to find this account.',
      );
    }

    if (!refreshedUser.emailVerified) {
      await refreshedUser.sendEmailVerification();
      await _auth.signOut();

      throw FirebaseAuthException(
        code: 'email-not-verified',
        message: 'Your email is not verified. We have sent another verification link. Please check your inbox.',
      );
    }

    return credential;
  }

  // Google Sign-In
  Future<UserCredential> signInWithGoogle() async {
    await _initializeGoogleSignIn();

    final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

    final GoogleSignInAuthentication googleAuth =
        await googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    return await _auth.signInWithCredential(credential);
  }

  // Get Firebase ID token for authenticated backend requests
  Future<String> getIdToken({bool forceRefresh = false}) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please login before accessing the backend.');
    }

    final token = await user.getIdToken(forceRefresh);

    if (token == null || token.isEmpty) {
      throw Exception('Unable to retrieve Firebase ID token.');
    }

    return token;
  }

  // Logout
  Future<void> logout() async {
    await _auth.signOut();

    await _initializeGoogleSignIn();
    await _googleSignIn.signOut();
  }

  // Forgot password
  Future<void> forgotPassword(String email) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  // Current user
  User? get currentUser => _auth.currentUser;
}
