import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiMethods {
  static const String baseUrl = 'https://spw.demo-tunisie.tn/api';
  
  // Authentication endpoints
  static const String eplogin = '/oauth';
  static const String epverifyPin = '/postAuth/verifPin';
  static const String epverifySms = '/postAuth/verifSms';
  static const String epresendSms = '/postAuth/resendSms';

  // User endpoints
  static const String epgetUserProfile = '/user/profile';
  static const String epupdateUserProfile = '/user/update';
  static const String epchangePassword = '/user/change-password';

  // Wallet endpoints
  static const String epgetWalletBalance = '/wallet/balance';
  static const String epwalletTransfer = '/wallet/transfer';
  static const String eptransactionHistory = '/wallet/transactions';

  // Payment endpoints
  static const String epinitiatePayment = '/payment/initiate';
  static const String epconfirmPayment = '/payment/confirm';

  // Headers
  static Map<String, String> get defaultHeaders => {
    'Content-Type': 'application/x-www-form-urlencoded',
  };

  static Map<String, String> getHeadersWithToken(String token) {
    return {
      'Content-Type': 'application/x-www-form-urlencoded',
      'token': token,
    };
  }

  // Error handling
  static Map<String, dynamic> handleError(dynamic e, {String customMessage = 'An error occurred'}) {
    print('API Error: $e');
    return {
      'success': false,
      'code': '99',
      'message': e.toString().contains('SocketException') 
          ? 'Network connection failed'
          : customMessage,
      'error': e.toString(),
    };
  }

  // Response parsing
  static Map<String, dynamic> parseResponse(http.Response response) {
    try {
      final responseData = json.decode(response.body);
      return {
        'success': response.statusCode == 200,
        'statusCode': response.statusCode,
        ...responseData,
      };
    } catch (e) {
      return {
        'success': false,
        'statusCode': response.statusCode,
        'message': 'Failed to parse response',
        'error': e.toString(),
      };
    }
  }

  // ============ AUTHENTICATION METHODS ============

  /// Sign in with email and password
  static Future<Map<String, dynamic>> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final url = Uri.parse('$baseUrl$eplogin');
      
      final response = await http.post(
        url,
        headers: defaultHeaders,
        body: {
          'email': email,
          'password': password,
        },
      );

      final result = parseResponse(response);
      
      // Save token if login successful
      if (result['success'] == true && result['code'] == '00' && result['token'] != null) {
        await _saveToken(result['token']);
      }

      return result;
    } catch (e) {
      return handleError(e, customMessage: 'Login failed');
    }
  }

  /// Verify PIN after login
  static Future<Map<String, dynamic>> verifyUserPin({
    required String pin,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$epverifyPin');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'pin': pin,
        },
      );

      final result = parseResponse(response);
      
      // Save user data if verification successful
      if (result['success'] == true && result['code'] == '00') {
        await saveUserData(result);
      }

      return result;
    } catch (e) {
      return handleError(e, customMessage: 'PIN verification failed');
    }
  }

  /// Verify SMS code
  static Future<Map<String, dynamic>> verifySmsCode({
    required String smsCode,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$epverifySms');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'smsCode': smsCode,
        },
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'SMS verification failed');
    }
  }

  /// Resend SMS code
  static Future<Map<String, dynamic>> resendSmsCode() async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$epresendSms');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to resend SMS');
    }
  }



// ============ VERIFICATION METHODS ============

/// Verify user identity with CIN and phone
static Future<Map<String, dynamic>> verifyIdentity({
  required String phone,
  required String cinNumber,
  required String otpMethod, // 'sms' or 'email'
  String countryId = '177', // Default to Tunisia
}) async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/verifIdentite');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
      body: {
        'idPays': countryId,
        'phone': phone,
        'numIdentite': cinNumber,
        'typeEnvoiscode': otpMethod,
      },
    );

    return parseResponse(response);
  } catch (e) {
    return handleError(e, customMessage: 'Identity verification failed');
  }
}

/// Resend verification code
static Future<Map<String, dynamic>> resendVerificationCode({
  required String phone,
  required String cinNumber,
  required String otpMethod,
  String countryId = '177',
}) async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/resendVerification');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
      body: {
        'idPays': countryId,
        'phone': phone,
        'numIdentite': cinNumber,
        'typeEnvoiscode': otpMethod,
      },
    );

    return parseResponse(response);
  } catch (e) {
    return handleError(e, customMessage: 'Failed to resend verification code');
  }
}

/// Confirm verification code
static Future<Map<String, dynamic>> confirmVerificationCode({
  required String code,
  required String verificationId,
}) async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/confirmVerification');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
      body: {
        'code': code,
        'verificationId': verificationId,
      },
    );

    return parseResponse(response);
  } catch (e) {
    return handleError(e, customMessage: 'Code verification failed');
  }
}

// ============ COUNTRY METHODS ============

/// Get available countries
static Future<Map<String, dynamic>> getCountries() async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/countries');
    
    final response = await http.get(
      url,
      headers: getHeadersWithToken(token),
    );

    return parseResponse(response);
  } catch (e) {
    return handleError(e, customMessage: 'Failed to load countries');
  }
}

// ============ UTILITY METHODS ============

/// Get country ID by name
static String getCountryId(String countryName) {
  final countryMap = {
    'Tunisia': '177',
    'Canada': '38',
    'United Kingdom': '76',
    'Algeria': '3',
    'France': '74',
    'Germany': '81',
  };
  
  return countryMap[countryName] ?? '177'; // Default to Tunisia
}

/// Validate phone number format
static bool isValidPhoneNumber(String phone) {
  return phone.length == 8 && RegExp(r'^[0-9]+$').hasMatch(phone);
}

/// Validate CIN number format
static bool isValidCIN(String cin) {
  return cin.length == 8 && RegExp(r'^[0-9]+$').hasMatch(cin);
}


// ============ VERIFICATION CODE METHODS ============

/// Verify security code for identity verification
static Future<Map<String, dynamic>> verifySecurityCode({
  required String code,
}) async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/verifScodeIdentite');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
      body: {
        'scode': code,
      },
    );

    final result = parseResponse(response);
    
    // Save any new token if returned
    if (result['success'] == true && result['code'] == '00' && result['token'] != null) {
      await _saveToken(result['token']);
    }

    return result;
  } catch (e) {
    return handleError(e, customMessage: 'Code verification failed');
  }
}

/// Resend security code
static Future<Map<String, dynamic>> resendSecurityCode() async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/resendScode');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
    );

    return parseResponse(response);
  } catch (e) {
    return handleError(e, customMessage: 'Failed to resend security code');
  }
}

/// Validate code format
static bool isValidVerificationCode(String code) {
  return code.length == 6 && RegExp(r'^[0-9]+$').hasMatch(code);
}

/// Mask contact information for display
static String maskContactValue(String value, String contactMethod) {
  if (contactMethod == 'email') {
    // Mask email: show first 3 characters and domain
    final parts = value.split('@');
    if (parts.length == 2) {
      final username = parts[0];
      final domain = parts[1];
      if (username.length <= 3) {
        return value;
      }
      return '${username.substring(0, 3)}***@$domain';
    }
    return value;
  } else {
    // Mask phone number: show last 4 digits
    if (value.length <= 4) {
      return value;
    }
    return '*** *** ${value.substring(value.length - 4)}';
  }
}

// ============ PIN VERIFICATION METHODS ============

/// Verify user PIN
static Future<Map<String, dynamic>> verifyPin({
  required String pin,
}) async {
  try {
    final token = await _getToken();
    if (token.isEmpty) {
      return {
        'success': false,
        'code': '98',
        'message': 'Authentication token missing',
      };
    }

    final url = Uri.parse('$baseUrl/postAuth/verifPin');
    
    final response = await http.post(
      url,
      headers: getHeadersWithToken(token),
      body: {
        'pin': pin,
      },
    );

    final result = parseResponse(response);
    
    // Save user data if PIN verification successful
    if (result['success'] == true && result['code'] == '00') {
      await saveUserData(result);
    }

    return result;
  } catch (e) {
    return handleError(e, customMessage: 'PIN verification failed');
  }
}

/// Verify PIN with biometric authentication (uses stored PIN)
static Future<Map<String, dynamic>> verifyPinWithBiometrics() async {
  try {
    final storedPin = await getUserPin();
    if (storedPin == null) {
      return {
        'success': false,
        'code': '97',
        'message': 'No stored PIN found',
      };
    }

    return await verifyPin(pin: storedPin);
  } catch (e) {
    return handleError(e, customMessage: 'Biometric authentication failed');
  }
}

/// Validate PIN format
static bool isValidPin(String pin) {
  return pin.length == 6 && RegExp(r'^[0-9]+$').hasMatch(pin);
}

/// Check if biometric authentication is available
static Future<bool> isBiometricAvailable() async {
  try {
    final LocalAuthentication localAuth = LocalAuthentication();
    final bool canAuthenticate = await localAuth.canCheckBiometrics;
    
    if (!canAuthenticate) {
      return false;
    }

    final List<BiometricType> availableBiometrics = 
        await localAuth.getAvailableBiometrics();

    return availableBiometrics.isNotEmpty;
  } on PlatformException catch (e) {
    print('Error checking biometrics: $e');
    return false;
  }
}

/// Get available biometric types
static Future<List<BiometricType>> getAvailableBiometrics() async {
  try {
    final LocalAuthentication localAuth = LocalAuthentication();
    return await localAuth.getAvailableBiometrics();
  } on PlatformException catch (e) {
    print('Error getting available biometrics: $e');
    return [];
  }
}

/// Authenticate with biometrics
static Future<bool> authenticateWithBiometrics({
  String localizedReason = 'Authenticate to access your account',
  bool biometricOnly = true,
  bool useErrorDialogs = true,
  bool stickyAuth = true,
}) async {
  try {
    final LocalAuthentication localAuth = LocalAuthentication();
    final bool didAuthenticate = await localAuth.authenticate(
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
    throw _convertBiometricException(e);
  } catch (e) {
    print('Authentication error: $e');
    throw Exception('Authentication failed: ${e.toString()}');
  }
}

/// Convert biometric exception to user-friendly message
static Exception _convertBiometricException(PlatformException e) {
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

/// Get biometric icon based on type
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

/// Get biometric display text based on type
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

/// Get biometric API value based on type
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
/// Get contact method display text
static String getContactMethodText(String contactMethod) {
  return contactMethod == 'email' ? 'email' : 'phone number';
}
  // ============ USER PROFILE METHODS ============

  /// Get user profile information
  static Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$getUserProfile');
      
      final response = await http.get(
        url,
        headers: getHeadersWithToken(token),
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to load user profile');
    }
  }

  /// Update user profile
  static Future<Map<String, dynamic>> updateUserProfile({
    required Map<String, dynamic> profileData,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$updateUserProfile');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: profileData,
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to update profile');
    }
  }

  /// Change user password
  static Future<Map<String, dynamic>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$changePassword');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        },
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to change password');
    }
  }

  // ============ WALLET METHODS ============

  /// Get wallet balance
  static Future<Map<String, dynamic>> getWalletBalance() async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$getWalletBalance');
      
      final response = await http.get(
        url,
        headers: getHeadersWithToken(token),
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to load wallet balance');
    }
  }

  /// Transfer money to another wallet
  static Future<Map<String, dynamic>> walletTransfer({
    required String recipientPhone,
    required double amount,
    required String pin,
    String? description,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$walletTransfer');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'recipientPhone': recipientPhone,
          'amount': amount.toString(),
          'pin': pin,
          if (description != null) 'description': description,
        },
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Transfer failed');
    }
  }

  /// Get transaction history
  static Future<Map<String, dynamic>> getTransactionHistory({
    int page = 1,
    int limit = 20,
    String? startDate,
    String? endDate,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      var url = Uri.parse('$baseUrl$eptransactionHistory?page=$page&limit=$limit');
      
      if (startDate != null) {
        url = Uri.parse('$url&startDate=$startDate');
      }
      if (endDate != null) {
        url = Uri.parse('$url&endDate=$endDate');
      }

      final response = await http.get(
        url,
        headers: getHeadersWithToken(token),
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Failed to load transactions');
    }
  }

  // ============ PAYMENT METHODS ============

  /// Initiate a payment
  static Future<Map<String, dynamic>> initiatePayment({
    required String merchantId,
    required double amount,
    required String description,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$initiatePayment');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'merchantId': merchantId,
          'amount': amount.toString(),
          'description': description,
        },
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Payment initiation failed');
    }
  }

  /// Confirm payment with PIN
  static Future<Map<String, dynamic>> confirmPayment({
    required String paymentId,
    required String pin,
  }) async {
    try {
      final token = await _getToken();
      if (token.isEmpty) {
        return {
          'success': false,
          'code': '98',
          'message': 'Authentication token missing',
        };
      }

      final url = Uri.parse('$baseUrl$confirmPayment');
      
      final response = await http.post(
        url,
        headers: getHeadersWithToken(token),
        body: {
          'paymentId': paymentId,
          'pin': pin,
        },
      );

      return parseResponse(response);
    } catch (e) {
      return handleError(e, customMessage: 'Payment confirmation failed');
    }
  }

  // ============ TOKEN MANAGEMENT ============

  /// Save token to shared preferences
  static Future<void> _saveToken(String token) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      print('Token saved successfully');
    } catch (e) {
      print('Error saving token: $e');
      throw Exception('Failed to save authentication token');
    }
  }

  /// Get token from shared preferences
  static Future<String> _getToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('token') ?? '';
    } catch (e) {
      print('Error getting token: $e');
      return '';
    }
  }

  /// Clear token (logout)
  static Future<void> clearToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');
      // Clear all user data
      await prefs.remove('userPin');
      await prefs.remove('isFirst');
      await prefs.remove('nextToken');
      await prefs.remove('firstName');
      await prefs.remove('lastName');
      await prefs.remove('userName');
      await prefs.remove('email');
      await prefs.remove('birthDate');
      await prefs.remove('soldeAvoir');
      await prefs.remove('session');
      await prefs.remove('action');
      await prefs.remove('ville');
      await prefs.remove('adresse');
      await prefs.remove('enable');
      await prefs.remove('phone');
      await prefs.remove('plafond');
      await prefs.remove('smsValidation');
      await prefs.remove('etat');
      await prefs.remove('idUnique');
      await prefs.remove('idPays');
      await prefs.remove('niveau');
      await prefs.remove('soldeWallet');
      await prefs.remove('nbPoint');
      await prefs.remove('actualStatus');
      await prefs.remove('typeVerification');
      await prefs.remove('pinForPaiement');
      await prefs.remove('type');
      
      print('Token and user data cleared successfully');
    } catch (e) {
      print('Error clearing token: $e');
    }
  }

  // ============ USER DATA MANAGEMENT ============

  /// Save user data to shared preferences
  static Future<void> saveUserData(Map<String, dynamic> responseData) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      
      // Save main response data
      if (responseData['nextToken'] != null) {
        await prefs.setString('nextToken', responseData['nextToken']);
      }
     
      // Save user object data
      if (responseData['user'] != null) {
        final user = responseData['user'];
        
        await prefs.setString('firstName', user['FirstName'] ?? '');
        await prefs.setString('lastName', user['LastName'] ?? '');
        await prefs.setString('userName', user['UserName'] ?? '');
        await prefs.setString('email', user['Email'] ?? '');
        await prefs.setString('birthDate', user['BirthDate'] ?? '');
        await prefs.setDouble('soldeAvoir', double.tryParse(user['SoldeAvoir']?.toString() ?? '0.0') ?? 0.0);
        await prefs.setString('session', user['Session'] ?? '');
        await prefs.setInt('action', int.tryParse(user['Action']?.toString() ?? '0') ?? 0);
        await prefs.setString('ville', user['Ville'] ?? '');
        await prefs.setString('adresse', user['Adresse'] ?? '');
        await prefs.setString('enable', user['Enable'] ?? '');
        await prefs.setString('phone', user['Phone'] ?? '');
        await prefs.setDouble('plafond', double.tryParse(user['plafond']?.toString() ?? '0.0') ?? 0.0);
        await prefs.setString('smsValidation', user['smsValidation'] ?? '');
        await prefs.setString('etat', user['etat'] ?? '');
        await prefs.setString('idUnique', user['id_unique'] ?? '');
        await prefs.setInt('idPays', int.tryParse(user['idPays']?.toString() ?? '0') ?? 0);
        await prefs.setInt('niveau', int.tryParse(user['Niveau']?.toString() ?? '0') ?? 0);
        await prefs.setDouble('soldeWallet', double.tryParse(user['SoldeWallet']?.toString() ?? '0.0') ?? 0.0);
        await prefs.setInt('nbPoint', int.tryParse(user['nbPoint']?.toString() ?? '0') ?? 0);
        await prefs.setString('actualStatus', user['actualStatus'] ?? '');
        await prefs.setString('typeVerification', user['typeVerification'] ?? '');
        await prefs.setInt('pinForPaiement', int.tryParse(user['pinForPaiement']?.toString() ?? '0') ?? 0);
        await prefs.setString('type', user['type'] ?? '');
      }
      
      print('User data saved to SharedPreferences successfully');
    } catch (e) {
      print('Error saving user data to SharedPreferences: $e');
      throw Exception('Failed to save user data');
    }
  }

  /// Save PIN to shared preferences
  static Future<void> saveUserPin(String pin) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('userPin', pin);
      await prefs.setBool('isFirst', false);
      print('PIN saved successfully');
    } catch (e) {
      print('Error saving PIN: $e');
      throw Exception('Failed to save PIN');
    }
  }

  /// Get stored PIN
  static Future<String?> getUserPin() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('userPin');
    } catch (e) {
      print('Error getting PIN: $e');
      return null;
    }
  }

  /// Check if user is logged in
  static Future<bool> isUserLoggedIn() async {
    try {
      final token = await _getToken();
      return token.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  /// Check if it's user's first time
  static Future<bool> isFirstTimeUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool('isFirst') ?? true;
    } catch (e) {
      return true;
    }
  }

  /// Get stored user data
  static Future<Map<String, dynamic>> getUserData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return {
        'firstName': prefs.getString('firstName') ?? '',
        'lastName': prefs.getString('lastName') ?? '',
        'userName': prefs.getString('userName') ?? '',
        'email': prefs.getString('email') ?? '',
        'phone': prefs.getString('phone') ?? '',
        'soldeWallet': prefs.getDouble('soldeWallet') ?? 0.0,
        'soldeAvoir': prefs.getDouble('soldeAvoir') ?? 0.0,
        'idUnique': prefs.getString('idUnique') ?? '',
        'ville': prefs.getString('ville') ?? '',
        'adresse': prefs.getString('adresse') ?? '',
        'isFirstTime': prefs.getBool('isFirst') ?? true,
        'userPin': prefs.getString('userPin'),
      };
    } catch (e) {
      return {};
    }
  }

  /// Get wallet balance from local storage
  static Future<double> getLocalWalletBalance() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getDouble('soldeWallet') ?? 0.0;
    } catch (e) {
      return 0.0;
    }
  }

  /// Update local wallet balance
  static Future<void> updateLocalWalletBalance(double newBalance) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble('soldeWallet', newBalance);
    } catch (e) {
      print('Error updating local wallet balance: $e');
    }
  }
}