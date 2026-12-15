import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

enum LockMode { unlock, setup }

class LockScreen extends StatefulWidget {
  final LockMode mode;
  final VoidCallback onSuccess;
  final bool allowCancel;

  const LockScreen({
    super.key,
    required this.mode,
    required this.onSuccess,
    this.allowCancel = false,
  });

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  static const int _pinLength = 4;

  String _entered = '';
  String? _firstSetupPin;
  String? _error;
  bool _canUseBiometric = false;

  @override
  void initState() {
    super.initState();
    if (widget.mode == LockMode.unlock) {
      _initBiometrics();
    }
  }

  Future<void> _initBiometrics() async {
    final supported = await AuthService.instance.isBiometricSupported();
    final enabled = await AuthService.instance.isBiometricEnabled();
    if (!mounted) return;
    setState(() {
      _canUseBiometric = supported && enabled;
    });
    if (_canUseBiometric) {
      await _triggerBiometric();
    }
  }

  Future<void> _triggerBiometric() async {
    final ok = await AuthService.instance.authenticateWithBiometrics();
    if (ok && mounted) {
      widget.onSuccess();
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_entered.length >= _pinLength) return;
    HapticFeedback.lightImpact();
    setState(() {
      _entered += digit;
      _error = null;
    });

    if (_entered.length == _pinLength) {
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (!mounted) return;
      if (widget.mode == LockMode.unlock) {
        final ok = await AuthService.instance.verifyPin(_entered);
        if (!mounted) return;
        if (ok) {
          widget.onSuccess();
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _entered = '';
            _error = 'PIN errato. Riprova.';
          });
        }
      } else {
        if (_firstSetupPin == null) {
          setState(() {
            _firstSetupPin = _entered;
            _entered = '';
          });
        } else if (_firstSetupPin == _entered) {
          await AuthService.instance.setPin(_entered);
          if (!mounted) return;
          widget.onSuccess();
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _firstSetupPin = null;
            _entered = '';
            _error = 'I PIN non coincidono. Reinserisci.';
          });
        }
      }
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  String get _title {
    if (widget.mode == LockMode.unlock) return 'Sblocca My Wallet';
    return _firstSetupPin == null ? 'Imposta un PIN' : 'Conferma il PIN';
  }

  String get _subtitle {
    if (widget.mode == LockMode.unlock) {
      return 'Inserisci il tuo PIN a 4 cifre${_canUseBiometric ? ' o usa l\'impronta' : ''}';
    }
    return _firstSetupPin == null
        ? 'Scegli un PIN a 4 cifre per proteggere le tue finanze'
        : 'Inserisci nuovamente il PIN per confermare';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: widget.allowCancel
          ? AppBar(
              backgroundColor: Colors.transparent,
              leading: IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: () => Navigator.of(context).pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 78,
                height: 78,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primaryBlue.withValues(alpha: 0.22),
                      blurRadius: 28,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Image.asset('img/icon.png', fit: BoxFit.contain),
              ),
              const SizedBox(height: 24),
              Text(
                _title,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pinLength, (i) {
                  final filled = i < _entered.length;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    margin: const EdgeInsets.symmetric(horizontal: 10),
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: filled ? AppColors.skyBlue : Colors.transparent,
                      border: Border.all(
                        color: filled ? AppColors.skyBlue : AppColors.border,
                        width: 2,
                      ),
                      boxShadow: filled
                          ? [
                              BoxShadow(
                                color: AppColors.primaryBlue.withValues(
                                  alpha: 0.55,
                                ),
                                blurRadius: 10,
                              ),
                            ]
                          : null,
                    ),
                  );
                }),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 22,
                child: _error != null
                    ? Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.expense,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    : null,
              ),
              const Spacer(),
              _buildKeypad(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
    ];

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: row.map(_buildDigitKey).toList(),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _canUseBiometric
                ? _buildActionKey(
                    icon: Icons.fingerprint_rounded,
                    color: AppColors.skyBlue,
                    onTap: _triggerBiometric,
                  )
                : const SizedBox(width: 74, height: 74),
            _buildDigitKey('0'),
            _buildActionKey(
              icon: Icons.backspace_outlined,
              color: AppColors.textSecondary,
              onTap: _onBackspace,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDigitKey(String digit) {
    return InkWell(
      onTap: () => _onDigit(digit),
      borderRadius: BorderRadius.circular(37),
      child: Container(
        width: 74,
        height: 74,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surface,
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          digit,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildActionKey({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(37),
      child: Container(
        width: 74,
        height: 74,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceElevated.withValues(alpha: 0.6),
          border: Border.all(color: AppColors.border),
        ),
        child: Icon(icon, color: color, size: 28),
      ),
    );
  }
}
