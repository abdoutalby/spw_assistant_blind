import 'package:flutter/material.dart';
import 'package:spw_assistant/controllers/api_methodes.dart';
import 'package:spw_assistant/screens/authentication/sign_in_screen.dart';
import 'package:spw_assistant/screens/authentication/verify_pin_screen.dart';
import 'package:spw_assistant/screens/dashboard/dashboard_screen.dart';

void main() {
  runApp(const BankingAppForBlind());
}

class BankingAppForBlind extends StatelessWidget {
  const BankingAppForBlind({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Voice Banking for Blind Users',
      theme: ThemeData.dark(),
      home: const AuthWrapper(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _isLoading = true;
  bool _isAuthenticated = false;
  bool _showBiometricPrompt = false;

  @override
  void initState() {
    super.initState();
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    try {
      // Check if user is logged in
      final isLoggedIn = await ApiMethods.isUserLoggedIn();
      
      if (isLoggedIn) {
        // Check if biometric is available and enabled
        final biometricAvailable = await ApiMethods.isBiometricAvailable();
        final userData = await ApiMethods.getUserData();
        final hasStoredPin = userData['userPin'] != null;
        
        if (biometricAvailable && hasStoredPin && !_isAuthenticated) {
          // Show biometric authentication
          setState(() {
            _showBiometricPrompt = true;
          });
          await _authenticateWithBiometrics();
        } else {
          // User is logged in but no biometric, go to dashboard
          setState(() {
            _isAuthenticated = true;
            _isLoading = false;
          });
        }
      } else {
        // User not logged in, go to login
        setState(() {
          _isAuthenticated = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error checking auth status: $e');
      setState(() {
        _isAuthenticated = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _authenticateWithBiometrics() async {
    try {
      final authResult = await ApiMethods.authenticateWithBiometrics();
      
      if (authResult == true) {
        setState(() {
          _isAuthenticated = true;
          _showBiometricPrompt = false;
          _isLoading = false;
        });
      } else {
        // Biometric failed, fall back to PIN verification
        setState(() {
          _showBiometricPrompt = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Biometric authentication error: $e');
      setState(() {
        _showBiometricPrompt = false;
        _isLoading = false;
      });
    }
  }

  void _onBiometricSkip() {
    setState(() {
      _showBiometricPrompt = false;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_showBiometricPrompt) {
      return _buildBiometricPrompt();
    }

    return _isAuthenticated ? const DashboardScreen() : const SignInPage();
  }

  Widget _buildLoadingScreen() {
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
              'SPW Assistant',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Colors.black,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Loading your banking experience...',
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

  Widget _buildBiometricPrompt() {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F7),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C5CE7),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6C5CE7).withOpacity(0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.fingerprint_rounded,
                  size: 50,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 32),
              const Text(
                'Welcome Back',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              const Text(
                'Use your fingerprint to quickly access your SPW Assistant',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _authenticateWithBiometrics,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6C5CE7),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: const Text(
                    'Authenticate with Biometrics',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _onBiometricSkip,
                child: const Text(
                  'Use PIN Instead',
                  style: TextStyle(
                    fontSize: 14,
                    color: Color(0xFF6C5CE7),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}