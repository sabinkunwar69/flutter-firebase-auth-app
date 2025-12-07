import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

enum AuthState { initializing, unauthenticated, authenticating, authenticated, needsVerification }

class AuthController with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  late StreamSubscription<User?> _authStateListener;

  AuthState _authState = AuthState.initializing;
  AuthState get authState => _authState;

  User? _user;
  User? get user => _user;

  AuthController() {
    _authStateListener = _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  @override
  void dispose() {
    _authStateListener.cancel();
    super.dispose();
  }

  Future<void> _onAuthStateChanged(User? user) async {
    _user = user;
    if (user == null) {
      _authState = AuthState.unauthenticated;
    } else {
      // For Google Sign In, email is always verified.
      if (user.providerData.any((info) => info.providerId == 'google.com')) {
        _authState = AuthState.authenticated;
      } else {
        try {
          await user.reload();
          _user = _auth.currentUser;
          if (_user != null && _user!.emailVerified) {
            _authState = AuthState.authenticated;
          } else {
            _authState = AuthState.needsVerification;
          }
        } catch (e) {
          _authState = AuthState.unauthenticated;
        }
      }
    }
    notifyListeners();
  }

  Future<String?> login(String email, String password) async {
    _setAuthenticating();
    try {
      await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
      return null;
    } on FirebaseAuthException catch (e) {
      _authState = AuthState.unauthenticated;
      notifyListeners();
      return e.message;
    }
  }

  Future<String?> signInWithGoogle() async {
    _setAuthenticating();
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        _authState = AuthState.unauthenticated;
        notifyListeners();
        return 'Google Sign In cancelled.';
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await _auth.signInWithCredential(credential);
      return null;
    } on FirebaseAuthException catch (e) {
      _authState = AuthState.unauthenticated;
      notifyListeners();
      return e.message;
    } catch (e) {
      _authState = AuthState.unauthenticated;
      notifyListeners();
      return e.toString();
    }
  }

  Future<String?> register(String email, String password) async {
    _setAuthenticating();
    try {
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
      await userCredential.user?.sendEmailVerification();
      return null;
    } on FirebaseAuthException catch (e) {
      _authState = AuthState.unauthenticated;
      notifyListeners();
      return e.message;
    }
  }

  Future<String?> sendPasswordResetEmail(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    }
  }

  Future<void> resendVerificationEmail() async {
    if (_user != null && !_user!.emailVerified) {
      await _user!.sendEmailVerification();
    }
  }

  Future<void> checkEmailVerification() async {
    if (_user != null && !_user!.emailVerified) {
      try {
        await _user!.reload();
        if (_user!.emailVerified) {
          _authState = AuthState.authenticated;
          notifyListeners();
        }
      } catch (e) {
        // Handle reload error
      }
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    // Also sign out from Google
    if (await _googleSignIn.isSignedIn()) {
      await _googleSignIn.signOut();
    }
  }

  void _setAuthenticating() {
    _authState = AuthState.authenticating;
    notifyListeners();
  }
}
