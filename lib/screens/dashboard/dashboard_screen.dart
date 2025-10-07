import 'dart:async';
import 'package:flutter/material.dart';
import 'package:spw_assistant/controllers/api_methodes.dart';
import 'package:spw_assistant/controllers/services/voice_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isListening = false;
  String _currentState = 'main_menu';
  String _lastCommand = '';
  Map<String, dynamic> _pendingTransaction = {};
  String _lastSpokenText = '';
  String _selectedLanguage = 'english';
  bool _biometricEnabled = true;
  bool _isProcessing = false;
  bool _isLoading = true;
  double _currentBalance = 0.0;
  String _userName = '';
  
  // Chat messages
  final List<ChatMessage> _chatMessages = [];

  @override
  void initState() {
    super.initState();
    _initializeDashboard();
  }

  Future<void> _initializeDashboard() async {
    // Load user data
    final userData = await ApiMethods.getUserData();
    setState(() {
      _userName = '${userData['firstName']} ${userData['lastName']}';
      _currentBalance = userData['soldeWallet'] ?? 0.0;
    });

    // Initialize voice banking services
    final initResult = await VoiceBankingService.initializeBankingApp();
    
    setState(() {
      _biometricEnabled = initResult['biometricEnabled'] ?? true;
      _isLoading = false;
    });

    if (initResult['success'] == true) {
      // Set up TTS completion handler
      VoiceBankingService.setTtsCompletionHandler(() {
        if (_currentState != 'confirming' && _currentState != 'processing' && _currentState != 'authenticating') {
          Future.delayed(const Duration(milliseconds: 500), () {
            _startListening();
          });
        }
      });

      _addMessage('app', VoiceBankingService.getText('welcome'), speak: false);
    } else {
      _addMessage('app', 'Failed to initialize banking services', speak: false);
    }
  }

  void _addMessage(String sender, String text, {bool speak = true}) {
    if (_isProcessing) return;
    
    setState(() {
      _chatMessages.add(ChatMessage(
        sender: sender,
        text: text,
        timestamp: DateTime.now(),
      ));
    });
    
    if (speak) {
      _speak(text);
    }
  }

  void _speak(String text) async {
    if (_isProcessing) return;
    
    _lastSpokenText = text;
    await VoiceBankingService.speak(text);
  }

  void _startListening() async {
    final result = await VoiceBankingService.startListening(
      onResult: _processCommand,
    );
    
    if (result['success'] == true) {
      setState(() => _isListening = true);
      _addMessage('app', result['message'] ?? 'Listening...', speak: false);
    }
  }

  void _processCommand(String command) {
    if (_isProcessing) return;
    
    print("Processing command: $command");
    _lastCommand = command;
    
    // Avoid duplicate messages by checking the last message
    if (_chatMessages.isEmpty || _chatMessages.last.text != command) {
      _addMessage('user', command, speak: false);
    }
    
    _stopListening();

    if (command.contains('repeat') || command.contains('again')) {
      _speak(_lastSpokenText);
      return;
    }

    if (command.contains('cancel') || command.contains('back')) {
      _currentState = 'main_menu';
      _pendingTransaction.clear();
      _addMessage('app', VoiceBankingService.getText('cancelled'));
      return;
    }

    if (command.contains('stop') || command.contains('exit')) {
      _addMessage('app', VoiceBankingService.getText('goodbye'));
      return;
    }

    switch (_currentState) {
      case 'main_menu':
        _handleMainMenu(command);
        break;
      case 'transfer_recipient':
        _handleTransferRecipient(command);
        break;
      case 'transfer_amount':
        _handleTransferAmount(command);
        break;
      case 'transfer_pin':
        _handleTransferPin(command);
        break;
      case 'confirming':
        _handleConfirmation(command);
        break;
      case 'language_selection':
        _handleLanguageSelection(command);
        break;
      case 'authenticating':
        _handleAuthentication(command);
        break;
      default:
        _handleMainMenu(command);
        break;
    }
  }

  void _handleMainMenu(String command) {
    if (command.contains('balance')) {
      _showBalance();
    } else if (command.contains('transfer') || command.contains('send')) {
      _currentState = 'transfer_recipient';
      _addMessage('app', VoiceBankingService.getText('transfer_prompt'));
    } else if (command.contains('history') || command.contains('transaction')) {
      _showTransactionHistory();
    } else if (command.contains('language') || command.contains('langue') || command.contains('لغة')) {
      _currentState = 'language_selection';
      _addMessage('app', VoiceBankingService.getText('language_prompt'));
    } else if (command.contains('menu') || command.contains('help') || command.contains('option')) {
      _showMainMenu();
    } else if (command.contains('logout') || command.contains('sign out')) {
      _confirmAction("logout", VoiceBankingService.getText('confirm_logout'));
    } else if (command.contains('profile') || command.contains('account')) {
      _showUserProfile();
    } else {
      _addMessage('app', VoiceBankingService.getText('not_understood'));
    }
  }

  void _showBalance() async {
    final balanceResult = await VoiceBankingService.getBalance();
    _addMessage('app', balanceResult['message']);
  }

  void _showUserProfile() async {
    final profileResult = await VoiceBankingService.getUserProfile();
    if (profileResult['success'] == true) {
      final profile = profileResult['profile'];
      String profileMessage = "Your profile: ";
      profileMessage += "Name: ${profile['firstName']} ${profile['lastName']}. ";
      profileMessage += "Email: ${profile['email']}. ";
      profileMessage += "Phone: ${profile['phone']}. ";
      _addMessage('app', profileMessage);
    } else {
      _addMessage('app', 'Unable to load profile information');
    }
  }

  void _handleLanguageSelection(String command) {
    if (command.contains('english') || command.contains('anglais') || command.contains('إنجليزي')) {
      _changeLanguage('english');
    } else if (command.contains('french') || command.contains('français') || command.contains('فرنسي')) {
      _changeLanguage('french');
    } else if (command.contains('arabic') || command.contains('arabe') || command.contains('عربي')) {
      _changeLanguage('arabic');
    } else {
      _addMessage('app', VoiceBankingService.getText('not_understood'));
      _startListening();
    }
  }

  void _changeLanguage(String language) async {
    final result = await VoiceBankingService.changeLanguage(language);
    
    if (result['success'] == true) {
      setState(() {
        _selectedLanguage = language;
      });
      
      _addMessage('app', result['message']);
      _currentState = 'main_menu';
    } else {
      _addMessage('app', result['message']);
    }
  }

  void _showMainMenu() {
    _addMessage('app', VoiceBankingService.getText('menu_options'));
  }

  void _handleTransferRecipient(String command) {
    final phoneResult = VoiceBankingService.extractPhoneNumber(command);

    if (phoneResult['success'] == true) {
      _pendingTransaction['recipientPhone'] = phoneResult['phone'];
      _currentState = 'transfer_amount';
      String message = 'Transferring to ${phoneResult['phone']}. ${VoiceBankingService.getText('amount_prompt')}';
      _addMessage('app', message);
    } else {
      _addMessage('app', phoneResult['message']);
      _startListening();
    }
  }

  void _handleTransferAmount(String command) {
    final amountResult = VoiceBankingService.extractAmount(command);
    
    if (amountResult['success'] == true) {
      double amount = amountResult['amount'];
      
      if (amount <= 0) {
        _addMessage('app', 'Amount must be positive. Please say a valid amount.');
        _startListening();
        return;
      }
      
      _pendingTransaction['amount'] = amount;
      _currentState = 'transfer_pin';
      _addMessage('app', 'Please say your 6-digit PIN to authorize the transfer.');
    } else {
      _addMessage('app', amountResult['message'] ?? VoiceBankingService.getText('invalid_amount'));
      _startListening();
    }
  }

  void _handleTransferPin(String command) {
    final pinResult = VoiceBankingService.extractAmount(command);
    
    if (pinResult['success'] == true) {
      String pin = pinResult['amount'].toInt().toString().padLeft(6, '0');
      if (pin.length == 6) {
        _pendingTransaction['pin'] = pin;
        _confirmTransfer();
      } else {
        _addMessage('app', 'PIN must be 6 digits. Please say your 6-digit PIN.');
        _startListening();
      }
    } else {
      _addMessage('app', 'Please say your 6-digit PIN.');
      _startListening();
    }
  }

  void _confirmTransfer() {
    _currentState = 'confirming';
    
    String recipientPhone = _pendingTransaction['recipientPhone'];
    double amount = _pendingTransaction['amount'];
    
    String message = VoiceBankingService.getText('confirm_transfer', params: {
      'amount': amount.toStringAsFixed(2),
      'recipient': recipientPhone
    });
    
    _addMessage('app', '$message Say "Yes" to confirm with fingerprint or "No" to cancel.');
  }

  void _confirmAction(String action, String message) {
    _currentState = 'confirming';
    _pendingTransaction['action'] = action;
    _addMessage('app', '$message Say "Yes" to confirm or "No" to cancel.');
  }

  void _handleConfirmation(String command) {
    if (command.contains('yes') || command.contains('confirm') || command.contains('proceed') ||
        command.contains('oui') || command.contains('نعم')) {
      if (_pendingTransaction['action'] == 'logout') {
        _logoutUser();
      } else {
        _authenticateBiometric();
      }
    } else if (command.contains('no') || command.contains('cancel') || 
               command.contains('non') || command.contains('لا')) {
      _addMessage('app', VoiceBankingService.getText('cancelled'));
      _currentState = 'main_menu';
      _pendingTransaction.clear();
    } else {
      _addMessage('app', 'Please say "Yes" to confirm or "No" to cancel.');
      _startListening();
    }
  }

  void _handleAuthentication(String command) {
    if (command.contains('voice') || command.contains('skip') || command.contains('استمر') || command.contains('continuer')) {
      _executeTransfer();
    } else if (command.contains('cancel') || command.contains('annuler') || command.contains('إلغاء')) {
      _addMessage('app', VoiceBankingService.getText('cancelled'));
      _currentState = 'main_menu';
      _pendingTransaction.clear();
    } else {
      _addMessage('app', 'Say "Skip" to use voice confirmation or "Cancel" to abort.');
      _startListening();
    }
  }

  Future<void> _authenticateBiometric() async {
    _currentState = 'authenticating';
    _addMessage('app', VoiceBankingService.getText('biometric_prompt'));

    final authResult = await VoiceBankingService.authenticateWithBiometrics();

    if (authResult['success'] == true) {
      _addMessage('app', authResult['message']);
      _executeTransfer();
    } else {
      _addMessage('app', authResult['message']);
      _addMessage('app', 'Say "Skip" to use voice confirmation or "Cancel" to abort.');
      _startListening();
    }
  }

  void _executeTransfer() async {
    _isProcessing = true;
    _currentState = 'processing';
    
    String recipientPhone = _pendingTransaction['recipientPhone'];
    double amount = _pendingTransaction['amount'];
    String pin = _pendingTransaction['pin'];
    
    _addMessage('app', VoiceBankingService.getText('transfer_processing'));
    
    final transferResult = await VoiceBankingService.processTransfer(
      recipientPhone: recipientPhone,
      amount: amount,
      pin: pin,
      description: 'Voice banking transfer',
    );
    
    if (transferResult['success'] == true) {
      // Update local balance
      setState(() {
        _currentBalance = transferResult['newBalance'] ?? _currentBalance;
      });
      
      _addMessage('app', transferResult['message']);
      _currentState = 'main_menu';
      _pendingTransaction.clear();
    } else {
      _addMessage('app', transferResult['message']);
      _currentState = 'main_menu';
      _pendingTransaction.clear();
    }
    
    _isProcessing = false;
  }

  void _showTransactionHistory() async {
    final historyResult = await VoiceBankingService.getTransactionHistory();
    _addMessage('app', historyResult['message']);
  }

  Future<void> _logoutUser() async {
    final logoutResult = await VoiceBankingService.logout();
    _addMessage('app', logoutResult['message'] ?? VoiceBankingService.getText('goodbye'));
    
    // Navigate back to login after delay
    Future.delayed(const Duration(seconds: 2), () {
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    });
  }

  void _stopListening() async {
    final result = await VoiceBankingService.stopListening();
    if (result['success'] == true) {
      setState(() => _isListening = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5F5F7),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C5CE7).withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 36,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Loading Dashboard',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Preparing your voice banking experience...',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 20),
              const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: Column(
          children: [
            // Header Section - Matches your app design
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(24),
                  bottomRight: Radius.circular(24),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 20,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // App Bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'SPW Assistant',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          Text(
                            'Voice Banking',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      // Status Indicator
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: _isListening ? Colors.green[50] : Colors.grey[100],
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: _isListening ? Colors.green[300]! : Colors.grey[300]!,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isListening ? Icons.mic_rounded : Icons.mic_off_rounded,
                              color: _isListening ? Colors.green[600] : Colors.grey[600],
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              _isListening ? 'LISTENING' : 'READY',
                              style: TextStyle(
                                color: _isListening ? Colors.green[600] : Colors.grey[600],
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // User Welcome and Balance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Welcome,',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            _userName.split(' ').first,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            'Balance',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey[600],
                            ),
                          ),
                          Text(
                            '${_currentBalance.toStringAsFixed(2)} TND',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF6C5CE7),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 20),
                  
                  // Language Selector
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Language',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        DropdownButton<String>(
                          value: _selectedLanguage,
                          underline: const SizedBox(),
                          style: TextStyle(
                            color: const Color(0xFF6C5CE7),
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              _changeLanguage(newValue);
                            }
                          },
                          items: <String>['english', 'french', 'arabic']
                              .map<DropdownMenuItem<String>>((String value) {
                            return DropdownMenuItem<String>(
                              value: value,
                              child: Text(
                                value == 'english' ? 'English' : 
                                value == 'french' ? 'Français' : 'العربية',
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // Biometric Status
            if (_biometricEnabled)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF6C5CE7).withOpacity(0.2),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.fingerprint_rounded,
                      color: const Color(0xFF6C5CE7),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Biometric Security Enabled',
                      style: TextStyle(
                        color: const Color(0xFF6C5CE7),
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            
            // Chat Messages Section
            Expanded(
              child: Container(
                color: Colors.white,
                child: ListView.builder(
                  padding: const EdgeInsets.all(16),
                  reverse: true,
                  itemCount: _chatMessages.length,
                  itemBuilder: (context, index) {
                    final message = _chatMessages[_chatMessages.length - 1 - index];
                    return ChatBubble(
                      message: message,
                      isUser: message.sender == 'user',
                    );
                  },
                ),
              ),
            ),
            
            // Status Bar
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  top: BorderSide(
                    color: Colors.grey[200]!,
                    width: 1,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _getStateIcon(),
                    color: _getStateColor(),
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Status: ${_getStateText()}',
                      style: TextStyle(
                        color: Colors.grey[700],
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (_isProcessing)
                    const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF6C5CE7)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      
      // Voice Control Button
      floatingActionButton: Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: FloatingActionButton(
          onPressed: () {
            if (_isListening) {
              _stopListening();
            } else {
              _startListening();
            }
          },
          backgroundColor: _isListening ? const Color(0xFF6C5CE7) : const Color(0xFF6C5CE7),
          foregroundColor: Colors.white,
          elevation: 4,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _isListening 
                ? const Icon(Icons.stop_rounded, size: 24, key: ValueKey('stop'))
                : const Icon(Icons.mic_rounded, size: 24, key: ValueKey('mic')),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  // Helper methods for state display
  IconData _getStateIcon() {
    switch (_currentState) {
      case 'listening': return Icons.hearing_rounded;
      case 'processing': return Icons.autorenew_rounded;
      case 'authenticating': return Icons.fingerprint_rounded;
      case 'confirming': return Icons.help_outline_rounded;
      case 'transfer_pin': return Icons.lock_rounded;
      default: return Icons.dashboard_rounded;
    }
  }

  Color _getStateColor() {
    switch (_currentState) {
      case 'listening': return Colors.green;
      case 'processing': return Colors.orange;
      case 'authenticating': return Colors.purple;
      case 'confirming': return Colors.yellow;
      case 'transfer_pin': return Colors.red;
      default: return const Color(0xFF6C5CE7);
    }
  }

  String _getStateText() {
    switch (_currentState) {
      case 'main_menu': return 'Main Menu';
      case 'transfer_recipient': return 'Selecting Recipient';
      case 'transfer_amount': return 'Entering Amount';
      case 'transfer_pin': return 'Entering PIN';
      case 'confirming': return 'Awaiting Confirmation';
      case 'processing': return 'Processing Transaction';
      case 'authenticating': return 'Biometric Authentication';
      case 'language_selection': return 'Language Selection';
      default: return _currentState;
    }
  }

  @override
  void dispose() {
    _stopListening();
    super.dispose();
  }
}

class ChatMessage {
  final String sender;
  final String text;
  final DateTime timestamp;

  ChatMessage({
    required this.sender,
    required this.text,
    required this.timestamp,
  });
}

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final bool isUser;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isUser,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!isUser)
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF6C5CE7),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.smart_toy_rounded, color: Colors.white, size: 18),
            ),
          if (!isUser) const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: isUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: isUser ? const Color(0xFF6C5CE7) : Colors.grey[100],
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    message.text,
                    style: TextStyle(
                      color: isUser ? Colors.white : Colors.grey[800],
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${message.timestamp.hour}:${message.timestamp.minute.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          if (isUser) const SizedBox(width: 8),
          if (isUser)
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
            ),
        ],
      ),
    );
  }
}