import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import '../services/pin_service.dart';
import '../widgets/pin_keypad.dart';

enum PinFlow {
  /// Opened from the news title: verify the PIN (or set it the first time),
  /// then go to the hidden chat.
  openChat,

  /// Opened from Settings: verify the current PIN, then set a new one.
  changePin,
}

enum _Step { verify, enterNew, confirmNew }

class PinScreen extends StatefulWidget {
  const PinScreen({super.key, required this.uid, this.flow = PinFlow.openChat});

  final String uid;
  final PinFlow flow;

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  bool _ready = false;
  bool _busy = false;
  _Step _step = _Step.verify;
  String _entered = '';
  String? _firstPin;
  String? _message;
  bool _messageIsError = false;
  int _wrongAttempts = 0;
  int _lockSeconds = 0;
  Timer? _lockTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    super.dispose();
  }

  Future<void> _init() async {
    bool hasPin = true;
    try {
      hasPin = await PinService.hasPin(widget.uid);
    } catch (_) {
      hasPin = true;
    }
    if (!mounted) return;
    setState(() {
      _ready = true;
      _step = hasPin ? _Step.verify : _Step.enterNew;
    });
  }

  bool get _locked => _lockSeconds > 0;

  void _onDigit(String digit) {
    if (_busy || _locked || _entered.length >= 4) return;
    setState(() {
      _entered += digit;
      _message = null;
      _messageIsError = false;
    });
    if (_entered.length == 4) {
      _submit();
    }
  }

  void _onBackspace() {
    if (_busy || _locked || _entered.isEmpty) return;
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _message = null;
      _messageIsError = false;
    });
  }

  Future<void> _submit() async {
    final pin = _entered;
    setState(() => _busy = true);

    try {
      if (_step == _Step.verify) {
        final ok = await PinService.verify(widget.uid, pin);
        if (!mounted) return;

        if (ok) {
          _wrongAttempts = 0;
          if (widget.flow == PinFlow.openChat) {
            Navigator.of(context).pop(true);
            return;
          }
          setState(() {
            _step = _Step.enterNew;
            _entered = '';
            _busy = false;
            _message = 'Choose your new 4-digit PIN';
            _messageIsError = false;
          });
        } else {
          _wrongAttempts++;
          if (_wrongAttempts >= 5) {
            _startLockout();
          } else {
            setState(() {
              _entered = '';
              _busy = false;
              _message = 'Wrong PIN. ${5 - _wrongAttempts} tries left.';
              _messageIsError = true;
            });
          }
        }
        return;
      }

      if (_step == _Step.enterNew) {
        setState(() {
          _firstPin = pin;
          _step = _Step.confirmNew;
          _entered = '';
          _busy = false;
          _message = null;
          _messageIsError = false;
        });
        return;
      }

      // confirmNew
      if (pin == _firstPin) {
        await PinService.savePin(widget.uid, pin);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _step = _Step.enterNew;
          _firstPin = null;
          _entered = '';
          _busy = false;
          _message = 'The two PINs did not match. Try again.';
          _messageIsError = true;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _entered = '';
        _busy = false;
        _message = 'Check your internet connection and try again.';
        _messageIsError = true;
      });
    }
  }

  void _startLockout() {
    _entered = '';
    _busy = false;
    _lockSeconds = 30;
    _message = 'Too many wrong tries. Wait 30 seconds.';
    _messageIsError = true;
    _lockTimer?.cancel();
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _lockSeconds--;
        if (_lockSeconds <= 0) {
          timer.cancel();
          _lockTimer = null;
          _wrongAttempts = 0;
          _message = null;
          _messageIsError = false;
        } else {
          _message = 'Too many wrong tries. Wait $_lockSeconds seconds.';
        }
      });
    });
    setState(() {});
  }

  String get _title {
    switch (_step) {
      case _Step.verify:
        return 'Enter your PIN';
      case _Step.enterNew:
        return widget.flow == PinFlow.changePin ? 'New PIN' : 'Set your PIN';
      case _Step.confirmNew:
        return 'Confirm PIN';
    }
  }

  String get _subtitle {
    switch (_step) {
      case _Step.verify:
        return 'The 4-digit PIN you set for Daily News.';
      case _Step.enterNew:
        return 'Pick 4 digits. Only you know them.';
      case _Step.confirmNew:
        return 'Type the same 4 digits again.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.navy,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(false),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    const SizedBox(height: 4),
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      child: const Icon(
                        Icons.lock_outline,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: Text(
                        _title,
                        key: ValueKey(_title),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 24),
                    PinDots(filled: _entered.length),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 44,
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: _busy
                              ? const SizedBox(
                                  key: ValueKey('pin-busy'),
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: Colors.white70,
                                  ),
                                )
                              : Text(
                                  _message ?? '',
                                  key: ValueKey(_message ?? ''),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: _messageIsError
                                        ? const Color(0xFFFFB4AB)
                                        : Colors.white70,
                                    fontSize: 13,
                                    fontWeight: _messageIsError
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_ready)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: PinKeypad(
                  onDigit: _onDigit,
                  onBackspace: _onBackspace,
                  enabled: !_busy && !_locked,
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: CircularProgressIndicator(color: Colors.white),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }
}
