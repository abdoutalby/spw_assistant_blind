import 'dart:async';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:local_auth/local_auth.dart';
import 'package:spw_assistant/controllers/api_methodes.dart';
import 'package:vibration/vibration.dart';

class VoiceBankingService {
  // Singleton instance
  static final VoiceBankingService _instance = VoiceBankingService._internal();
  factory VoiceBankingService() => _instance;
  VoiceBankingService._internal();

  // Services
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final LocalAuthentication _localAuth = LocalAuthentication();

  // State management
  bool _isListening = false;
  bool _isProcessing = false;
  String _selectedLanguage = 'english';
  bool _biometricEnabled = true;

  // Banking data - will be loaded from API
  double _balance = 0.0;
  List<Map<String, dynamic>> _transactions = [];
  Map<String, dynamic> _userProfile = {};

  // Language-specific content
  final Map<String, Map<String, String>> _languageContent = {
    'english': {
      'welcome': 'Welcome to Secure Voice Banking. Say "Menu" for available options.',
      'menu_options': 'Main Menu Options: Say "Balance" to check your account balance. Say "Transfer" to send money. Say "History" for transactions. Say "Language" to change language. Say "Logout" to exit.',
      'balance': 'Your current balance is %balance%.',
      'transfer_prompt': 'Who would you like to transfer to? Please provide the recipient phone number.',
      'amount_prompt': 'How much would you like to transfer?',
      'confirm_transfer': 'Please confirm: Transfer %amount% to %recipient%.',
      'confirm_logout': 'Are you sure you want to logout?',
      'transfer_complete': 'Transfer completed successfully. Your new balance is %balance%.',
      'transfer_processing': 'Processing transfer. Please wait...',
      'cancelled': 'Transaction cancelled.',
      'not_understood': 'I didn\'t understand that. Say "Menu" for available options.',
      'insufficient_funds': 'Insufficient funds. Your balance is %balance%. Please say a smaller amount.',
      'invalid_amount': 'Invalid amount. Please try again.',
      'recipient_not_found': 'Recipient not found. Please check the phone number.',
      'goodbye': 'Goodbye! Thank you for using Secure Voice Banking.',
      'language_prompt': 'Please choose your language. Say "English", "French", or "Arabic".',
      'language_changed': 'Language changed to %language%.',
      'biometric_prompt': 'Please authenticate using your fingerprint to confirm the transaction.',
      'biometric_success': 'Authentication successful. Processing your transaction.',
      'biometric_failed': 'Authentication failed. Please try again.',
      'biometric_unavailable': 'Biometric authentication is not available on this device.',
      'listening_start': 'I\'m listening... Please speak now.',
      'please_speak': 'Please speak your command.',
      'loading_data': 'Loading your account information...',
      'data_loaded': 'Account information loaded successfully.',
      'api_error': 'Unable to connect to banking services. Please try again later.',
    },
    'french': {
      'welcome': 'Bienvenue dans la Banque Vocale Sécurisée. Dites "Menu" pour les options disponibles.',
      'menu_options': 'Options du Menu Principal: Dites "Solde" pour vérifier votre solde. Dites "Transfert" pour envoyer de l\'argent. Dites "Historique" pour les transactions. Dites "Langue" pour changer la langue. Dites "Déconnexion" pour quitter.',
      'balance': 'Votre solde actuel est %balance%.',
      'transfer_prompt': 'À qui souhaitez-vous transférer? Veuillez fournir le numéro de téléphone du bénéficiaire.',
      'amount_prompt': 'Combien souhaitez-vous transférer?',
      'confirm_transfer': 'Veuillez confirmer: Transfert de %amount% à %recipient%.',
      'confirm_logout': 'Êtes-vous sûr de vouloir vous déconnecter?',
      'transfer_complete': 'Transfert terminé avec succès. Votre nouveau solde est %balance%.',
      'transfer_processing': 'Traitement du transfert. Veuillez patienter...',
      'cancelled': 'Transaction annulée.',
      'not_understood': 'Je n\'ai pas compris. Dites "Menu" pour les options disponibles.',
      'insufficient_funds': 'Fonds insuffisants. Votre solde est %balance%. Veuillez dire un montant plus petit.',
      'invalid_amount': 'Montant invalide. Veuillez réessayer.',
      'recipient_not_found': 'Bénéficiaire non trouvé. Veuillez vérifier le numéro de téléphone.',
      'goodbye': 'Au revoir! Merci d\'utiliser la Banque Vocale Sécurisée.',
      'language_prompt': 'Veuillez choisir votre langue. Dites "English", "French", ou "Arabic".',
      'language_changed': 'Langue changée en %language%.',
      'biometric_prompt': 'Veuillez vous authentifier en utilisant votre empreinte digitale pour confirmer la transaction.',
      'biometric_success': 'Authentification réussie. Traitement de votre transaction.',
      'biometric_failed': 'Authentification échouée. Veuillez réessayer.',
      'biometric_unavailable': 'L\'authentification biométrique n\'est pas disponible sur cet appareil.',
      'listening_start': 'J\'écoute... Veuillez parler maintenant.',
      'please_speak': 'Veuillez parler votre commande.',
      'loading_data': 'Chargement de vos informations de compte...',
      'data_loaded': 'Informations de compte chargées avec succès.',
      'api_error': 'Impossible de se connecter aux services bancaires. Veuillez réessayer plus tard.',
    },
    'arabic': {
      'welcome': 'مرحباً بكم في الخدمات المصرفية الصوتية الآمنة. قل "قائمة" للخيارات المتاحة.',
      'menu_options': 'خيارات القائمة الرئيسية: قل "رصيد" للتحقق من رصيدك. قل "تحويل" لإرسال الأموال. قل "سجل" للمعاملات. قل "لغة" لتغيير اللغة. قل "خروج" للإنهاء.',
      'balance': 'رصيدك الحالي هو %balance%.',
      'transfer_prompt': 'إلى من تريد التحويل؟ يرجى تقديم رقم هاتف المستلم.',
      'amount_prompt': 'كم تريد التحويل؟',
      'confirm_transfer': 'يرجى التأكيد: تحويل %amount% إلى %recipient%.',
      'confirm_logout': 'هل أنت متأكد أنك تريد تسجيل الخروج؟',
      'transfer_complete': 'تم التحويل بنجاح. رصيدك الجديد هو %balance%.',
      'transfer_processing': 'جاري معالجة التحويل. يرجى الانتظار...',
      'cancelled': 'تم إلغاء المعاملة.',
      'not_understood': 'لم أفهم ذلك. قل "قائمة" للخيارات المتاحة.',
      'insufficient_funds': 'رصيد غير كاف. رصيدك هو %balance%. يرجى قول مبلغ أصغر.',
      'invalid_amount': 'مبلغ غير صالح. يرجى المحاولة مرة أخرى.',
      'recipient_not_found': 'المستفيد غير موجود. يرجى التحقق من رقم الهاتف.',
      'goodbye': 'وداعاً! شكراً لاستخدامكم الخدمات المصرفية الصوتية الآمنة.',
      'language_prompt': 'يرجى اختيار لغتك. قل "English", "French", أو "Arabic".',
      'language_changed': 'تم تغيير اللغة إلى %language%.',
      'biometric_prompt': 'يرجى المصادقة باستخدام بصمة الإصبع لتأكيد المعاملة.',
      'biometric_success': 'تمت المصادقة بنجاح. جاري معالجة معاملتك.',
      'biometric_failed': 'فشلت المصادقة. يرجى المحاولة مرة أخرى.',
      'biometric_unavailable': 'المصادقة الحيوية غير متاحة على هذا الجهاز.',
      'listening_start': 'أنا أستمع... يرجى التحدث الآن.',
      'please_speak': 'يرجى التحدث بأمرك.',
      'loading_data': 'جاري تحميل معلومات حسابك...',
      'data_loaded': 'تم تحميل معلومات الحساب بنجاح.',
      'api_error': 'غير قادر على الاتصال بالخدمات المصرفية. يرجى المحاولة مرة أخرى لاحقاً.',
    }
  };

  // Language codes for speech recognition and TTS
  final Map<String, Map<String, String>> _languageCodes = {
    'english': {'stt': 'en_US', 'tts': 'en-US'},
    'french': {'stt': 'fr_FR', 'tts': 'fr-FR'},
    'arabic': {'stt': 'ar_SA', 'tts': 'ar-SA'}
  };

  // ============ INITIALIZATION METHODS ============

  /// Initialize speech services and load banking data
  static Future<Map<String, dynamic>> initializeBankingApp() async {
    try {
      final instance = VoiceBankingService();
      
      // Initialize speech services
      bool speechInitialized = await instance._speechToText.initialize();
      
      if (speechInitialized) {
        await instance._setLanguage();
        await instance._flutterTts.setSpeechRate(0.5);
        await instance._flutterTts.setPitch(1.0);
        await instance._flutterTts.setVolume(1.0);
        
        await instance._checkBiometricAvailability();
        
        // Load banking data from API
        final loadResult = await instance._loadBankingData();
        
        return {
          'success': true,
          'speechInitialized': true,
          'biometricEnabled': instance._biometricEnabled,
          'dataLoaded': loadResult['success'],
          'message': loadResult['message'],
        };
      } else {
        return {
          'success': false,
          'message': 'Speech recognition failed to initialize',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error initializing banking app: ${e.toString()}',
      };
    }
  }

  /// Load banking data from API
  Future<Map<String, dynamic>> _loadBankingData() async {
    try {
      // Check if user is logged in
      final isLoggedIn = await ApiMethods.isUserLoggedIn();
      if (!isLoggedIn) {
        return {
          'success': false,
          'message': 'User not logged in',
        };
      }

      // Load wallet balance
      final balanceResult = await ApiMethods.getWalletBalance();
      if (balanceResult['success'] == true) {
        _balance = balanceResult['soldeWallet'] ?? 0.0;
      } else {
        // Fallback to local storage
        final userData = await ApiMethods.getUserData();
        _balance = userData['soldeWallet'] ?? 0.0;
      }

      // Load transaction history
      final historyResult = await ApiMethods.getTransactionHistory(limit: 10);
      if (historyResult['success'] == true) {
        _transactions = List<Map<String, dynamic>>.from(historyResult['transactions'] ?? []);
      }

      // Load user profile
      final userData = await ApiMethods.getUserData();
      _userProfile = userData;

      return {
        'success': true,
        'message': _getText('data_loaded'),
      };
    } catch (e) {
      return {
        'success': false,
        'message': _getText('api_error'),
      };
    }
  }

  // ============ BANKING OPERATIONS USING API METHODS ============

  /// Get account balance from API
  static Future<Map<String, dynamic>> getBalance() async {
    try {
      final instance = VoiceBankingService();
      
      // Try to get fresh balance from API
      final balanceResult = await ApiMethods.getWalletBalance();
      
      if (balanceResult['success'] == true) {
        instance._balance = balanceResult['soldeWallet'] ?? instance._balance;
        return {
          'success': true,
          'balance': instance._balance,
          'message': instance._getText('balance'),
        };
      } else {
        // Fallback to cached balance
        return {
          'success': true,
          'balance': instance._balance,
          'message': instance._getText('balance'),
          'note': 'Using cached balance',
        };
      }
    } catch (e) {
      final instance = VoiceBankingService();
      return {
        'success': true,
        'balance': instance._balance,
        'message': instance._getText('balance'),
        'note': 'Using cached balance due to connection issue',
      };
    }
  }

  /// Process money transfer using API
  static Future<Map<String, dynamic>> processTransfer({
    required String recipientPhone,
    required double amount,
    required String pin,
    String? description,
  }) async {
    try {
      final instance = VoiceBankingService();
      
      // Validate inputs
      if (amount <= 0) {
        return {
          'success': false,
          'message': 'Amount must be positive',
        };
      }
      
      if (amount > instance._balance) {
        return {
          'success': false,
          'message': instance._getText('insufficient_funds'),
        };
      }

      // Use API method for wallet transfer
      final transferResult = await ApiMethods.walletTransfer(
        recipientPhone: recipientPhone,
        amount: amount,
        pin: pin,
        description: description ?? 'Voice banking transfer',
      );

      if (transferResult['success'] == true && transferResult['code'] == '00') {
        // Update local balance
        instance._balance -= amount;
        
        // Update local wallet balance in storage
        await ApiMethods.updateLocalWalletBalance(instance._balance);
        
        // Add to local transaction history
        instance._transactions.insert(0, {
          'date': DateTime.now().toString().split(' ')[0],
          'description': description ?? 'Transfer to $recipientPhone',
          'amount': -amount,
          'type': 'transfer'
        });

        return {
          'success': true,
          'newBalance': instance._balance,
          'message': instance._getText('transfer_complete'),
          'transactionId': transferResult['transactionId'],
        };
      } else {
        return {
          'success': false,
          'message': transferResult['message'] ?? 'Transfer failed',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error processing transfer: ${e.toString()}',
      };
    }
  }

  /// Get transaction history from API
  static Future<Map<String, dynamic>> getTransactionHistory({int limit = 5}) async {
    try {
      final instance = VoiceBankingService();
      
      // Try to get fresh data from API
      final historyResult = await ApiMethods.getTransactionHistory(limit: limit);
      
      if (historyResult['success'] == true) {
        instance._transactions = List<Map<String, dynamic>>.from(historyResult['transactions'] ?? []);
        
        String historyMessage = "Your recent transactions: ";
        for (var transaction in instance._transactions.take(limit)) {
          final amount = transaction['amount'] ?? 0.0;
          final type = amount >= 0 ? 'Deposit' : 'Withdrawal';
          historyMessage += "${transaction['date']}: ${transaction['description']}: \$${amount.abs().toStringAsFixed(2)}. ";
        }
        
        return {
          'success': true,
          'message': historyMessage,
          'transactions': instance._transactions.take(limit).toList(),
        };
      } else {
        // Fallback to local transactions
        if (instance._transactions.isEmpty) {
          return {
            'success': true,
            'message': 'No transactions found',
            'transactions': [],
          };
        }
        
        String historyMessage = "Your recent transactions: ";
        for (var transaction in instance._transactions.take(limit)) {
          final amount = transaction['amount'] ?? 0.0;
          historyMessage += "${transaction['date']}: ${transaction['description']}: \$${amount.abs().toStringAsFixed(2)}. ";
        }
        
        return {
          'success': true,
          'message': historyMessage,
          'transactions': instance._transactions.take(limit).toList(),
          'note': 'Using cached transactions',
        };
      }
    } catch (e) {
      final instance = VoiceBankingService();
      
      if (instance._transactions.isEmpty) {
        return {
          'success': true,
          'message': 'No transactions available',
          'transactions': [],
        };
      }
      
      String historyMessage = "Your recent transactions: ";
      for (var transaction in instance._transactions.take(limit)) {
        final amount = transaction['amount'] ?? 0.0;
        historyMessage += "${transaction['date']}: ${transaction['description']}: \$${amount.abs().toStringAsFixed(2)}. ";
      }
      
      return {
        'success': true,
        'message': historyMessage,
        'transactions': instance._transactions.take(limit).toList(),
        'note': 'Using cached transactions due to connection issue',
      };
    }
  }

  /// Verify PIN using API
  static Future<Map<String, dynamic>> verifyTransactionPin(String pin) async {
    try {
      final verifyResult = await ApiMethods.verifyUserPin(pin: pin);
      
      if (verifyResult['success'] == true && verifyResult['code'] == '00') {
        return {
          'success': true,
          'message': 'PIN verified successfully',
        };
      } else {
        return {
          'success': false,
          'message': verifyResult['message'] ?? 'Invalid PIN',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error verifying PIN: ${e.toString()}',
      };
    }
  }

  /// Get user profile information
  static Future<Map<String, dynamic>> getUserProfile() async {
    try {
      final userData = await ApiMethods.getUserData();
      
      return {
        'success': true,
        'profile': userData,
        'message': 'Profile loaded successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error loading profile: ${e.toString()}',
      };
    }
  }

  /// Logout user
  static Future<Map<String, dynamic>> logout() async {
    try {
      await ApiMethods.clearToken();
      
      return {
        'success': true,
        'message': 'Logged out successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error during logout: ${e.toString()}',
      };
    }
  }

  // ============ SPEECH METHODS (same as before) ============

  /// Start listening for speech input
  static Future<Map<String, dynamic>> startListening({
    required Function(String) onResult,
  }) async {
    try {
      final instance = VoiceBankingService();
      
      if (instance._isListening || !instance._speechToText.isAvailable || instance._isProcessing) {
        return {
          'success': false,
          'message': 'Speech recognition is not available or already listening',
        };
      }

      instance._isListening = true;
      
      // Play system sound and vibrate
      await instance._playSystemSound();
      await instance._vibrate();

      String sttLanguage = instance._languageCodes[instance._selectedLanguage]?['stt'] ?? 'en_US';

      await instance._speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            onResult(result.recognizedWords.toLowerCase());
          }
        },
        listenFor: const Duration(seconds: 10),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
        listenMode: stt.ListenMode.dictation,
        localeId: sttLanguage,
      );

      return {
        'success': true,
        'listening': true,
        'message': instance._getText('listening_start'),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error starting speech recognition: ${e.toString()}',
      };
    }
  }

  /// Stop listening for speech input
  static Future<Map<String, dynamic>> stopListening() async {
    try {
      final instance = VoiceBankingService();
      
      if (instance._isListening) {
        instance._speechToText.stop();
        instance._isListening = false;
        
        // Play system sound and vibrate when stopping
        await instance._playSystemSound();
        await instance._vibrate();

        return {
          'success': true,
          'listening': false,
        };
      }
      
      return {
        'success': false,
        'message': 'Speech recognition is not currently listening',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error stopping speech recognition: ${e.toString()}',
      };
    }
  }

  /// Speak text using TTS
  static Future<Map<String, dynamic>> speak(String text) async {
    try {
      final instance = VoiceBankingService();
      
      if (instance._isProcessing) {
        return {
          'success': false,
          'message': 'Cannot speak while processing',
        };
      }

      instance._lastSpokenText = text;
      await instance._flutterTts.speak(text);

      return {
        'success': true,
        'speaking': true,
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error speaking text: ${e.toString()}',
      };
    }
  }

  /// Set TTS completion handler
  static void setTtsCompletionHandler(Function handler) {
    final instance = VoiceBankingService();
    instance._flutterTts.setCompletionHandler(() => handler());
  }

  // ============ LANGUAGE METHODS ============

  /// Change application language
  static Future<Map<String, dynamic>> changeLanguage(String language) async {
    try {
      final instance = VoiceBankingService();
      
      if (!instance._languageContent.containsKey(language)) {
        return {
          'success': false,
          'message': 'Language not supported',
        };
      }

      instance._selectedLanguage = language;
      await instance._setLanguage();

      return {
        'success': true,
        'language': language,
        'message': instance._getText('language_changed', params: {'language': language}),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error changing language: ${e.toString()}',
      };
    }
  }

  /// Get available languages
  static Map<String, dynamic> getAvailableLanguages() {
    final instance = VoiceBankingService();
    return {
      'success': true,
      'languages': instance._languageContent.keys.toList(),
      'currentLanguage': instance._selectedLanguage,
    };
  }

  // ============ BIOMETRIC METHODS ============

  /// Authenticate with biometrics
  static Future<Map<String, dynamic>> authenticateWithBiometrics() async {
    try {
      final instance = VoiceBankingService();
      
      if (!instance._biometricEnabled) {
        return {
          'success': false,
          'message': instance._getText('biometric_unavailable'),
        };
      }

      bool authenticated = await instance._localAuth.authenticate(
        localizedReason: instance._getText('biometric_prompt'),
        options: const AuthenticationOptions(
          biometricOnly: true,
          useErrorDialogs: true,
          stickyAuth: true,
        ),
      );

      if (authenticated) {
        return {
          'success': true,
          'message': instance._getText('biometric_success'),
        };
      } else {
        return {
          'success': false,
          'message': instance._getText('biometric_failed'),
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Biometric authentication error: ${e.toString()}',
      };
    }
  }

  // ============ UTILITY METHODS ============

  /// Get text for specific key in current language
  static String getText(String key, {Map<String, String>? params}) {
    final instance = VoiceBankingService();
    return instance._getText(key, params: params);
  }

  /// Extract amount from speech command
  static Map<String, dynamic> extractAmount(String command) {
    try {
      final numbers = RegExp(r'\d+(\.\d{1,2})?').allMatches(command);
      if (numbers.isNotEmpty) {
        String amountStr = numbers.first.group(0)!;
        double amount = double.parse(amountStr);
        
        return {
          'success': true,
          'amount': amount,
        };
      } else {
        return {
          'success': false,
          'message': 'No valid amount found in command',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error extracting amount: ${e.toString()}',
      };
    }
  }

  /// Extract phone number from speech command
  static Map<String, dynamic> extractPhoneNumber(String command) {
    try {
      // Look for 8-digit phone numbers (Tunisian format)
      final phoneRegex = RegExp(r'\b\d{8}\b');
      final matches = phoneRegex.allMatches(command);
      
      if (matches.isNotEmpty) {
        String phone = matches.first.group(0)!;
        return {
          'success': true,
          'phone': phone,
        };
      } else {
        return {
          'success': false,
          'message': 'No valid phone number found. Please say an 8-digit number.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error extracting phone number: ${e.toString()}',
      };
    }
  }

  /// Get current application state
  static Map<String, dynamic> getAppState() {
    final instance = VoiceBankingService();
    return {
      'success': true,
      'isListening': instance._isListening,
      'isProcessing': instance._isProcessing,
      'selectedLanguage': instance._selectedLanguage,
      'biometricEnabled': instance._biometricEnabled,
      'balance': instance._balance,
    };
  }

  // ============ PRIVATE METHODS ============

  Future<void> _checkBiometricAvailability() async {
    try {
      bool canCheckBiometrics = await _localAuth.canCheckBiometrics;
      List<BiometricType> availableBiometrics = await _localAuth.getAvailableBiometrics();
      
      _biometricEnabled = canCheckBiometrics && availableBiometrics.contains(BiometricType.fingerprint);
    } catch (e) {
      print('Error checking biometric availability: $e');
      _biometricEnabled = false;
    }
  }

  Future<void> _setLanguage() async {
    String ttsLanguage = _languageCodes[_selectedLanguage]?['tts'] ?? 'en-US';
    await _flutterTts.setLanguage(ttsLanguage);
    
    String sttLanguage = _languageCodes[_selectedLanguage]?['stt'] ?? 'en_US';
    
    if (_isListening) {
      await stopListening();
    }
    
    await _speechToText.initialize(
      onStatus: (status) {
        print('Speech recognition status: $status');
      },
      onError: (error) {
        print('Speech recognition error: $error');
      },
    );
  }

  String _getText(String key, {Map<String, String>? params}) {
    String text = _languageContent[_selectedLanguage]![key] ?? _languageContent['english']![key]!;
    
    text = text.replaceAll('%balance%', _balance.toStringAsFixed(2));
    
    if (params != null) {
      params.forEach((paramKey, value) {
        text = text.replaceAll('%$paramKey%', value);
      });
    }
    
    return text;
  }

  Future<void> _playSystemSound() async {
    try {
      await SystemSound.play(SystemSoundType.click);
    } catch (e) {
      print('Error playing system sound: $e');
      await _vibrate();
    }
  }

  Future<void> _vibrate() async {
    try {
      if (await Vibration.hasVibrator() ?? false) {
        Vibration.vibrate(duration: 100);
      }
    } catch (e) {
      print('Vibration error: $e');
    }
  }

  String get _lastSpokenText => '';
  set _lastSpokenText(String value) {}
}