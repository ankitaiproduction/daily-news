import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 4-dot PIN display. A dot grows and fills in as each digit is typed.
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.filled, this.count = 4});

  final int filled;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final on = i < filled;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: SizedBox(
            width: 26,
            height: 26,
            child: Center(
              child: AnimatedScale(
                scale: on ? 1 : 0.72,
                duration: const Duration(milliseconds: 170),
                curve: Curves.easeOutBack,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 170),
                  curve: Curves.easeOut,
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? Colors.white : Colors.transparent,
                    border: Border.all(
                      color: on ? Colors.white : Colors.white70,
                      width: 2.4,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

/// The 3x4 keypad used by every PIN screen.
///
/// The keys are big, and the whole square around each key is the touch area -
/// not just the circle - so a thumb that lands a little off still counts.
/// Every press dips the key, lights it up and gives a tiny vibration.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
  });

  final void Function(String digit) onDigit;
  final VoidCallback onBackspace;
  final bool enabled;

  /// Height of one key row and the size of the round key inside it.
  static const double rowHeight = 96;
  static const double keySize = 86;

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '<'],
    ];

    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.45,
      duration: const Duration(milliseconds: 180),
      child: Column(
        children: rows.map((row) {
          return Row(
            children: row.map((key) {
              if (key.isEmpty) {
                return const Expanded(child: SizedBox(height: rowHeight));
              }
              if (key == '<') {
                return Expanded(
                  child: _PinKey(
                    enabled: enabled,
                    onTap: onBackspace,
                    background: Colors.white.withValues(alpha: 0.06),
                    child: const Icon(
                      Icons.backspace_outlined,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                );
              }
              return Expanded(
                child: _PinKey(
                  enabled: enabled,
                  onTap: () => onDigit(key),
                  child: Text(
                    key,
                    style: const TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            }).toList(),
          );
        }).toList(),
      ),
    );
  }
}

/// One keypad button: a round key drawn inside a full-cell touch area.
class _PinKey extends StatefulWidget {
  const _PinKey({
    required this.child,
    required this.onTap,
    required this.enabled,
    this.background = const Color(0x1AFFFFFF),
  });

  final Widget child;
  final VoidCallback onTap;
  final bool enabled;
  final Color background;

  @override
  State<_PinKey> createState() => _PinKeyState();
}

class _PinKeyState extends State<_PinKey> {
  bool _down = false;

  void _press(bool value) {
    if (_down == value) return;
    setState(() => _down = value);
  }

  void _handleTap() {
    if (!widget.enabled) return;
    HapticFeedback.selectionClick();
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled;

    return GestureDetector(
      // The whole cell is the button, so an off-centre tap still counts.
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => _press(true) : null,
      onTapUp: enabled ? (_) => _press(false) : null,
      onTapCancel: () => _press(false),
      onTap: enabled ? _handleTap : null,
      child: SizedBox(
        height: PinKeypad.rowHeight,
        child: Center(
          child: AnimatedScale(
            scale: _down ? 0.9 : 1,
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 120),
              curve: Curves.easeOut,
              width: PinKeypad.keySize,
              height: PinKeypad.keySize,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _down
                    ? Colors.white.withValues(alpha: 0.26)
                    : widget.background,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
