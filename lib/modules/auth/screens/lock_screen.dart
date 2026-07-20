import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:avm_app/modules/auth/providers/auth_provider.dart';

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _inputPin = '';
  String _firstPin = ''; // Used during setup process
  bool _isSetupMode = false;
  String _message = 'Enter your PIN to unlock';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkBiometrics();
    });
  }

  void _checkBiometrics() async {
    final authState = ref.read(authProvider);
    if (authState.hasPin && authState.isBiometricEnabled) {
      await ref.read(authProvider.notifier).authenticateWithBiometrics();
    }
  }

  void _onKeyPress(String val) {
    if (_inputPin.length >= 4) return;
    setState(() {
      _inputPin += val;
    });

    if (_inputPin.length == 4) {
      _handleSubmit();
    }
  }

  void _onBackspace() {
    if (_inputPin.isEmpty) return;
    setState(() {
      _inputPin = _inputPin.substring(0, _inputPin.length - 1);
    });
  }

  void _handleSubmit() async {
    final authState = ref.read(authProvider);
    final notifier = ref.read(authProvider.notifier);

    if (_isSetupMode) {
      if (_firstPin.isEmpty) {
        // Step 1: Save first entry and ask for confirmation
        setState(() {
          _firstPin = _inputPin;
          _inputPin = '';
          _message = 'Confirm your 4-digit PIN';
        });
      } else {
        // Step 2: Validate match
        if (_inputPin == _firstPin) {
          await notifier.setPin(_inputPin);
        } else {
          setState(() {
            _inputPin = '';
            _firstPin = '';
            _message = 'PINs did not match. Enter 4-digit PIN';
          });
        }
      }
    } else {
      if (authState.hasPin) {
        final success = await notifier.authenticate(_inputPin);
        if (!success) {
          setState(() {
            _inputPin = '';
            _message = 'Invalid PIN. Try again.';
          });
        }
      } else {
        // First-time launch, PIN setup required
        setState(() {
          _isSetupMode = true;
          _message = 'Create a new 4-digit PIN';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);

    // If PIN is not set yet, force setup mode
    if (authState.isInitialized && !authState.hasPin && !_isSetupMode) {
      _isSetupMode = true;
      _message = 'Create a new 4-digit PIN';
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Spacer(),
            Icon(
              Icons.lock_outline,
              size: 72,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'AVM APP',
              style: theme.textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _message,
              style: theme.textTheme.bodyMedium?.copyWith(color: Colors.grey),
            ),
            const SizedBox(height: 32),
            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                final filled = index < _inputPin.length;
                return Container(
                  width: 16,
                  height: 16,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? theme.colorScheme.primary : Colors.grey.shade300,
                  ),
                );
              }),
            ),
            const Spacer(),
            // Numeric Keypad
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: ['1', '2', '3'].map((n) => _buildKey(n)).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: ['4', '5', '6'].map((n) => _buildKey(n)).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: ['7', '8', '9'].map((n) => _buildKey(n)).toList(),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Biometric Unlock Button
                      _isSetupMode
                          ? const SizedBox(width: 70, height: 70)
                          : _buildBiometricButton(),
                      _buildKey('0'),
                      _buildBackspaceButton(),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildKey(String value) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 75,
      height: 75,
      child: OutlinedButton(
        onPressed: () => _onKeyPress(value),
        style: OutlinedButton.styleFrom(
          shape: const CircleBorder(),
          side: BorderSide(color: Colors.grey.shade300),
          padding: EdgeInsets.zero,
        ),
        child: Text(
          value,
          style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildBiometricButton() {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    if (!authState.isBiometricEnabled) {
      return const SizedBox(width: 75, height: 75);
    }
    return SizedBox(
      width: 75,
      height: 75,
      child: IconButton(
        icon: Icon(Icons.fingerprint, size: 36, color: theme.colorScheme.secondary),
        onPressed: _checkBiometrics,
      ),
    );
  }

  Widget _buildBackspaceButton() {
    return SizedBox(
      width: 75,
      height: 75,
      child: IconButton(
        icon: const Icon(Icons.backspace_outlined, size: 28),
        onPressed: _onBackspace,
      ),
    );
  }
}
