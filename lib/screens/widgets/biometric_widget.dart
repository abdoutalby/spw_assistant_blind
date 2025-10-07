import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class Biometric {
  static final LocalAuthentication _localAuth = LocalAuthentication();

  // Check if biometric authentication is available
  static Future<bool> isBiometricAvailable() async {
    try {
      final bool canAuthenticate = await _localAuth.canCheckBiometrics;
      
      if (!canAuthenticate) {
        return false;
      }

      final List<BiometricType> availableBiometrics = 
          await _localAuth.getAvailableBiometrics();

      return availableBiometrics.isNotEmpty;
    } on PlatformException catch (e) {
      print('Error checking biometrics: $e');
      return false;
    }
  }

  // Get available biometric types
  static Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _localAuth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      print('Error getting available biometrics: $e');
      return [];
    }
  }

  // Get the first available biometric type
  static Future<BiometricType?> getFirstAvailableBiometric() async {
    try {
      final List<BiometricType> availableBiometrics = 
          await getAvailableBiometrics();
      
      return availableBiometrics.isNotEmpty ? availableBiometrics.first : null;
    } catch (e) {
      print('Error getting first biometric: $e');
      return null;
    }
  }

  // Authenticate with biometrics
  static Future<bool> authenticate({
    String localizedReason = 'Authenticate to access your account',
    bool biometricOnly = true,
    bool useErrorDialogs = true,
    bool stickyAuth = true,
  }) async {
    try {
      final bool didAuthenticate = await _localAuth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          biometricOnly: biometricOnly,
          useErrorDialogs: useErrorDialogs,
          stickyAuth: stickyAuth,
        ),
      );

      return didAuthenticate;
    } on PlatformException catch (e) {
      print('Biometric authentication error: $e');
      throw _convertPlatformException(e);
    } catch (e) {
      print('Authentication error: $e');
      throw Exception('Authentication failed: ${e.toString()}');
    }
  }

  // Convert biometric type to API value
  static String getBiometricApiValue(BiometricType type) {
    switch (type) {
      case BiometricType.face:
        return 'face';
      case BiometricType.iris:
        return 'iris';
      case BiometricType.fingerprint:
      default:
        return 'fingerprint';
    }
  }

  // Get icon for biometric type
  static IconData getBiometricIcon(BiometricType type) {
    switch (type) {
      case BiometricType.face:
        return Icons.face_rounded;
      case BiometricType.iris:
        return Icons.remove_red_eye_rounded;
      case BiometricType.fingerprint:
      default:
        return Icons.fingerprint_rounded;
    }
  }

  // Get display text for biometric type
  static String getBiometricText(BiometricType type) {
    switch (type) {
      case BiometricType.face:
        return 'Use Face ID';
      case BiometricType.iris:
        return 'Use Iris Scan';
      case BiometricType.fingerprint:
      default:
        return 'Use Fingerprint';
    }
  }

  // Handle platform exceptions and convert to user-friendly messages
  static Exception _convertPlatformException(PlatformException e) {
    switch (e.code) {
      case 'PasscodeNotSet':
        return Exception('Please set up device passcode to use biometric authentication');
      case 'LockedOut':
        return Exception('Too many failed attempts. Biometric authentication is temporarily locked');
      case 'NotEnrolled':
        return Exception('No biometric credentials enrolled on this device');
      case 'NotAvailable':
        return Exception('Biometric authentication is not available on this device');
      case 'PermanentlyLockedOut':
        return Exception('Biometric authentication is permanently locked. Please use PIN instead');
      case 'UserCanceled':
        return Exception('Authentication cancelled by user');
      case 'AuthenticationFailed':
        return Exception('Authentication failed. Please try again');
      default:
        return Exception('Biometric authentication error: ${e.message}');
    }
  }

  // Check if device supports biometric authentication
  static Future<Map<String, dynamic>> checkBiometricSupport() async {
    try {
      final bool canCheck = await _localAuth.canCheckBiometrics;
      final List<BiometricType> availableBiometrics = 
          await _localAuth.getAvailableBiometrics();

      return {
        'canCheckBiometrics': canCheck,
        'availableBiometrics': availableBiometrics,
        'isSupported': canCheck && availableBiometrics.isNotEmpty,
        'firstAvailableType': availableBiometrics.isNotEmpty ? availableBiometrics.first : null,
      };
    } on PlatformException catch (e) {
      print('Error checking biometric support: $e');
      return {
        'canCheckBiometrics': false,
        'availableBiometrics': [],
        'isSupported': false,
        'firstAvailableType': null,
        'error': e.message,
      };
    }
  }
}