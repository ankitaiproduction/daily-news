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

/// The 3x4 keypad used by every PIN screen. Keys are big so they are easy to
/// hit with one thumb.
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

  /// Height of one key row and the size of the round digit key.
  static const double rowHeight = 88;
  static const double keySize = 76;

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
                  child: SizedBox(
                    height: rowHeight,
                    child: Center(
                      child: SizedBox(
                        width: keySize,
                        height: keySize,
                        child: IconButton(
                          iconSize: 34,
                          padding: EdgeInsets.zero,
                          style: IconButton.styleFrom(
                            shape: const CircleBorder(),
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.06,
                            ),
                          ),
                          onPressed: enabled ? onBackspace : null,
                          icon: const Icon(
                            Icons.backspace_outlined,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }
              return Expanded(
                child: SizedBox(
                  height: rowHeight,
                  child: Center(
                    child: SizedBox(
                      width: keySize,
                      height: keySize,
                      child: TextButton(
                        style: TextButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: EdgeInsets.zero,
                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                          disabledBackgroundColor: Colors.white.withValues(
                            alpha: 0.06,
                          ),
                        ),
                        onPressed: enabled ? () => onDigit(key) : null,
                        child: Text(
                          key,
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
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
