import 'package:material_ui/material_ui.dart';

/// 4-dot PIN display + the 3x4 keypad used by every PIN screen.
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
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: on ? Colors.white : Colors.transparent,
            border: Border.all(color: Colors.white70, width: 2),
          ),
        );
      }),
    );
  }
}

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

  @override
  Widget build(BuildContext context) {
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '<'],
    ];

    return Column(
      children: rows.map((row) {
        return Row(
          children: row.map((key) {
            if (key.isEmpty) return const Expanded(child: SizedBox(height: 70));
            if (key == '<') {
              return Expanded(
                child: SizedBox(
                  height: 70,
                  child: Center(
                    child: IconButton(
                      iconSize: 30,
                      color: Colors.white,
                      onPressed: enabled ? onBackspace : null,
                      icon: const Icon(Icons.backspace_outlined),
                    ),
                  ),
                ),
              );
            }
            return Expanded(
              child: SizedBox(
                height: 70,
                child: Center(
                  child: TextButton(
                    style: TextButton.styleFrom(
                      shape: const CircleBorder(),
                      fixedSize: const Size(64, 64),
                      backgroundColor: Colors.white.withValues(alpha: 0.08),
                    ),
                    onPressed: enabled ? () => onDigit(key) : null,
                    child: Text(
                      key,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        );
      }).toList(),
    );
  }
}
