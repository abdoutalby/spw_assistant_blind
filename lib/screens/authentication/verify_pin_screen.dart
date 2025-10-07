import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';
import 'package:spw_assistant/controllers/api_methodes.dart';

class VerifyPinScreen extends StatefulWidget {
  const VerifyPinScreen({
    super.key,
  });

  @override
  _VerifyPinScreenState createState() => _VerifyPinScreenState();
}

class _VerifyPinScreenState extends State<VerifyPinScreen> {
  final TextEditingController _pinController = TextEditingController();
  final FocusNode _pinFocusNode = FocusNode();
  bool _obscureText = true;
  bool _isLoading = false;
  bool _isBiometricAvailable = false;
  bool _isFirstTime = true;
  BiometricType? _availableBiometric;
  String? _storedPin;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      FocusScope.of(context).requestFocus(_pinFocusNode);
      _initializeApp();
    });
  }

  Future<void> _initializeApp() async {
    await _loadSharedPreferences();
    await _checkBiometricAvailability();
    
    // If it's not first time and biometric is available, try biometric first
    if (!_isFirstTime && _isBiometricAvailable) {
      await _authenticateWithBiometrics();
    }
  }

  Future<void> _loadSharedPreferences() async {
    try {
      final userData = await ApiMethods.getUserData();
      setState(() {
        _isFirstTime = userData['isFirstTime'] ?? true;
        _storedPin = userData['userPin'];
      });
      
      print('Loaded from SharedPreferences - isFirst: $_isFirstTime, hasStoredPin: ${_storedPin != null}');
    } catch (e) {
      print('Error loading SharedPreferences: $e');
    }
  }

  Future<void> _savePin(String pin) async {
    try {
      await ApiMethods.saveUserPin(pin);
      setState(() {
        _storedPin = pin;
        _isFirstTime = false;
      });
      
      print('PIN saved successfully');
    } catch (e) {
      print('Error saving PIN: $e');
      throw Exception('Failed to save PIN');
    }
  }

  Future<void> _checkBiometricAvailability() async {
    final isAvailable = await ApiMethods.isBiometricAvailable();
    if (isAvailable) {
      final biometrics = await ApiMethods.getAvailableBiometrics();
      if (biometrics.isNotEmpty) {
        setState(() {
          _isBiometricAvailable = true;
          _availableBiometric = biometrics.first;
        });
      }
    }
  }

  void _verifyPin() async {
    if (_pinController.text.isEmpty) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // If it's first time, save the PIN and verify automatically
      if (_isFirstTime) {
        if (ApiMethods.isValidPin(_pinController.text)) {
          await _savePin(_pinController.text);
          
          // After saving PIN, verify it with API
          await _verifyPinWithApi();
        } else {
          setState(() {
            _isLoading = false;
          });
          _showError('PIN must be exactly 6 digits');
          return;
        }
      } else {
        // Not first time - verify with API
        await _verifyPinWithApi();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error: ${e.toString()}');
    }
  }

  Future<void> _verifyPinWithApi() async {
    try {
      // Use the extracted API method
      final result = await ApiMethods.verifyPin(pin: _pinController.text);

      setState(() {
        _isLoading = false;
      });

      print('Verify PIN API Response: $result');
      
      if (result['success'] == true && result['code'] == '00') {
        // Success case - PIN verification successful
        if (mounted) {
          Navigator.pushNamed(context, '/dashboard');
        }
      } else if (result['code'] == '01') {
        _showError(result['message'] ?? 'Incorrect PIN. Please try again.');
        setState(() {
          _pinController.clear();
        });
      } else {
        _showError(result['message'] ?? 'Unexpected response from server');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Network error: ${e.toString()}');
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    try {
      setState(() {
        _isLoading = true;
      });

      final bool didAuthenticate = await ApiMethods.authenticateWithBiometrics();

      setState(() {
        _isLoading = false;
      });

      if (didAuthenticate) {
        await _handleBiometricSuccess();
      } else {
        _showError('Authentication cancelled');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError(e.toString());
    }
  }

  Future<void> _handleBiometricSuccess() async {
    try {
      setState(() {
        _isLoading = true;
      });

      // Use the extracted API method for biometric verification
      final result = await ApiMethods.verifyPinWithBiometrics();

      setState(() {
        _isLoading = false;
      });

      print('Biometric PIN Verification Response: $result');
      
      if (result['success'] == true && result['code'] == '00') {
        // Success case - navigate to dashboard
        if (mounted) {
          Navigator.pushNamed(context, '/dashboard');
        }
      } else {
        _showError(result['message'] ?? 'Biometric authentication failed');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _showError('Error during biometric authentication: ${e.toString()}');
    }
  }

  IconData _getBiometricIcon() {
    return _availableBiometric != null 
        ? ApiMethods.getBiometricIcon(_availableBiometric!)
        : Icons.fingerprint_rounded;
  }

  String _getBiometricText() {
    return _availableBiometric != null 
        ? ApiMethods.getBiometricText(_availableBiometric!)
        : 'Use Fingerprint';
  }

  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 48,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Back Button
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade200, width: 1),
                        ),
                        child: IconButton(
                          icon: Icon(Icons.arrow_back_ios_new_rounded,
                              size: 20, color: Colors.grey.shade700),
                          padding: EdgeInsets.zero,
                          onPressed: () => Navigator.maybePop(context),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Header Section - Dynamic based on first time or not
                      _buildHeaderSection(),

                      const SizedBox(height: 40),

                      // PIN Input Section
                      _buildPinInputSection(),

                      const Spacer(),

                      // Action Section
                      _buildActionSection(),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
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
          child: Icon(
            _isFirstTime ? Icons.lock_open_rounded : Icons.lock_rounded,
            size: 36,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _isFirstTime ? 'Create your PIN' : 'Enter your PIN',
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            _isFirstTime 
                ? 'Create a 6-digit PIN to secure your account'
                : 'Enter your PIN to access your account',
            style: const TextStyle(
              fontSize: 16,
              color: Colors.grey,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );
  }

  Widget _buildPinInputSection() {
    return Column(
      children: [
        // PIN Input Field
        Container(
          constraints: const BoxConstraints(
            maxWidth: 400,
          ),
          child: TextField(
            controller: _pinController,
            focusNode: _pinFocusNode,
            obscureText: _obscureText,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            maxLength: 6, // Fixed to 6 digits
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Colors.black,
              letterSpacing: 4,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              hintText: _isFirstTime ? 'Create 6-digit PIN' : 'Enter PIN',
              hintStyle: const TextStyle(
                color: Colors.grey,
                letterSpacing: 0,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Colors.grey.shade300, width: 1),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFF6C5CE7), width: 2),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureText ? Icons.visibility_off_rounded : Icons.visibility_rounded,
                  color: Colors.grey.shade500,
                ),
                onPressed: () {
                  setState(() {
                    _obscureText = !_obscureText;
                  });
                },
              ),
              counterText: '',
            ),
            onChanged: (value) {
              setState(() {});
              // Auto-submit when 6 digits are entered for first-time users
              if (_isFirstTime && value.length == 6) {
                _verifyPin();
              }
            },
            onSubmitted: (value) {
              if (_pinController.text.length == 6) {
                _verifyPin();
              }
            },
          ),
        ),

        const SizedBox(height: 12),

        // PIN Length Indicator
        _buildPinLengthIndicator(),
      ],
    );
  }

  Widget _buildPinLengthIndicator() {
    final length = _pinController.text.length;
    final isFirstTime = _isFirstTime;
    
    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Length: $length',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade600,
            ),
          ),
          Text(
            '6 digits',
            style: TextStyle(
              fontSize: 12,
              color: length == 6 ? Colors.green : Colors.grey.shade600,
              fontWeight: length == 6 ? FontWeight.w600 : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionSection() {
    return Column(
      children: [
        // Action Button
        _buildActionButton(),

        // Biometric Option (only show if available and not first time)
        if (_isBiometricAvailable && !_isFirstTime) _buildBiometricOption(),

        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildActionButton() {
    final isValidPin = _pinController.text.isNotEmpty && 
        ApiMethods.isValidPin(_pinController.text);

    return Container(
      constraints: const BoxConstraints(maxWidth: 400),
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isValidPin && !_isLoading ? _verifyPin : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF6C5CE7),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              )
            : Text(
                _isFirstTime ? 'Create & Verify PIN' : 'Verify PIN',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }

  Widget _buildBiometricOption() {
    return Column(
      children: [
        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 16),
        Container(
          constraints: const BoxConstraints(maxWidth: 400),
          width: double.infinity,
          child: GestureDetector(
            onTap: _isLoading ? null : _authenticateWithBiometrics,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    _getBiometricIcon(),
                    size: 20,
                    color: const Color(0xFF6C5CE7),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _getBiometricText(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF6C5CE7),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}