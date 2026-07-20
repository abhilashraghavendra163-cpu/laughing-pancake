import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:avm_app/core/database/db_helper.dart';

class AuthState {
  final bool isInitialized;
  final bool hasPin;
  final bool isAuthenticated;
  final bool isBiometricEnabled;
  final String? errorMessage;

  AuthState({
    this.isInitialized = false,
    this.hasPin = false,
    this.isAuthenticated = false,
    this.isBiometricEnabled = false,
    this.errorMessage,
  });

  AuthState copyWith({
    bool? isInitialized,
    bool? hasPin,
    bool? isAuthenticated,
    bool? isBiometricEnabled,
    String? errorMessage,
  }) {
    return AuthState(
      isInitialized: isInitialized ?? this.isInitialized,
      hasPin: hasPin ?? this.hasPin,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isBiometricEnabled: isBiometricEnabled ?? this.isBiometricEnabled,
      errorMessage: errorMessage,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final LocalAuthentication _localAuth = LocalAuthentication();
  
  AuthNotifier() : super(AuthState()) {
    _init();
  }

  Future<void> _init() async {
    final prefs = await SharedPreferences.getInstance();
    final hasPin = prefs.containsKey('hashed_pin');
    final isBiometricEnabled = prefs.getBool('biometric_enabled') ?? false;
    
    state = AuthState(
      isInitialized: true,
      hasPin: hasPin,
      isAuthenticated: !hasPin, // If no PIN is configured, auto-authenticated
      isBiometricEnabled: isBiometricEnabled,
    );
  }

  String _hashPin(String pin) {
    final bytes = utf8.encode(pin);
    return sha256.convert(bytes).toString();
  }

  Future<bool> setPin(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final hashed = _hashPin(pin);
    await prefs.setString('hashed_pin', hashed);
    state = state.copyWith(hasPin: true, isAuthenticated: true);
    return true;
  }

  Future<bool> authenticate(String pin) async {
    final prefs = await SharedPreferences.getInstance();
    final savedHash = prefs.getString('hashed_pin');
    if (savedHash == null) {
      state = state.copyWith(isAuthenticated: true);
      return true;
    }
    
    final inputHash = _hashPin(pin);
    if (inputHash == savedHash) {
      state = state.copyWith(isAuthenticated: true);
      return true;
    } else {
      state = state.copyWith(errorMessage: 'Invalid PIN');
      return false;
    }
  }

  Future<bool> authenticateWithBiometrics() async {
    if (!state.isBiometricEnabled) return false;
    
    try {
      final canAuthenticate = await _localAuth.canCheckBiometrics || await _localAuth.isDeviceSupported();
      if (!canAuthenticate) return false;

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Please authenticate to unlock AVM APP',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

      if (didAuthenticate) {
        state = state.copyWith(isAuthenticated: true);
        return true;
      }
      return false;
    } catch (e) {
      state = state.copyWith(errorMessage: 'Biometric error: $e');
      return false;
    }
  }

  Future<void> setBiometricsEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('biometric_enabled', enabled);
    state = state.copyWith(isBiometricEnabled: enabled);
  }

  Future<void> removePin() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('hashed_pin');
    await prefs.remove('biometric_enabled');
    state = AuthState(
      isInitialized: true,
      hasPin: false,
      isAuthenticated: true,
      isBiometricEnabled: false,
    );
  }

  void logout() {
    if (state.hasPin) {
      state = state.copyWith(isAuthenticated: false);
    }
  }
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
