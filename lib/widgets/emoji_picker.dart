import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'pop_in.dart';

/// One tab of the emoji sheet: a name, a small icon and its emojis.
class EmojiSection {
  const EmojiSection(this.label, this.icon, this.emojis);

  final String label;
  final String icon;
  final List<String> emojis;
}

/// Every emoji the picker knows about, grouped into sections.
const List<EmojiSection> emojiSections = [
  EmojiSection('Smileys', '😀', [
    '😀', '😃', '😄', '😁', '😆', '😅', '🤣', '😂',
    '🙂', '🙃', '😉', '😊', '😇', '🥰', '😍', '🤩',
    '😘', '😗', '😚', '😙', '🥲', '😋', '😛', '😜',
    '🤪', '😝', '🤑', '🤗', '🤭', '🤫', '🤔', '🤐',
    '🤨', '😐', '😑', '😶', '😏', '😒', '🙄', '😬',
    '🤥', '😌', '😔', '😪', '🤤', '😴', '😷', '🤒',
    '🤕', '🤢', '🤮', '🤧', '🥵', '🥶', '🥴', '😵',
    '🤯', '🤠', '🥳', '😎', '🤓', '🧐', '😕', '😟',
    '🙁', '☹️', '😮', '😯', '😲', '😳', '🥺', '😦',
    '😧', '😨', '😰', '😥', '😢', '😭', '😱', '😖',
    '😣', '😞', '😓', '😩', '😫', '🥱', '😤', '😡',
    '😠', '🤬', '😈', '👿', '💀', '☠️', '💩', '🤡',
    '👻', '👽', '🤖', '😺', '😸', '😹', '😻', '😼',
    '😽', '🙀', '😿', '😾', '🙈', '🙉', '🙊', '💋',
  ]),
  EmojiSection('Gestures', '👍', [
    '👍', '👎', '👌', '🤌', '🤏', '✌️', '🤞', '🤟',
    '🤘', '🤙', '👈', '👉', '👆', '👇', '☝️', '✋',
    '🤚', '🖐', '🖖', '👋', '🤝', '🙏', '✍️', '💅',
    '🤳', '💪', '🦾', '🦵', '🦶', '👂', '👃', '👀',
    '👅', '👄', '🧠', '🫀', '🫁', '👶', '🧒', '👦',
    '👧', '🧑', '👨', '👩', '🧓', '👴', '👵', '🙋',
    '🙇', '🤦', '🤷', '👮', '🕵️', '💂', '👷', '🤴',
    '👸', '👳', '👲', '🧕', '🤵', '👰', '🤰', '🎅',
    '🦸', '🦹', '🧙', '🧚', '🧜', '🧝', '🧞', '🧟',
    '💆', '💇', '🚶', '🧍', '🧎', '🏃', '💃', '🕺',
    '👯', '🧖', '🧗', '👑', '🎓', '🎩',
  ]),
  EmojiSection('Hearts', '❤️', [
    '❤️', '🧡', '💛', '💚', '💙', '💜', '🖤', '🤍',
    '🤎', '💔', '❣️', '💕', '💞', '💓', '💗', '💖',
    '💘', '💝', '💟', '💌', '💐', '🌹', '🌷', '💍',
    '💎', '😍', '🥰', '😘', '💑', '💏', '👩‍❤️‍👨', '👨‍👩‍👧',
    '👪', '🤗', '🥺', '😻', '💫', '✨', '🎀', '🎁',
  ]),
  EmojiSection('Animals', '🐶', [
    '🐶', '🐱', '🐭', '🐹', '🐰', '🦊', '🐻', '🐼',
    '🐨', '🐯', '🦁', '🐮', '🐷', '🐸', '🐵', '🐔',
    '🐧', '🐦', '🐤', '🦆', '🦅', '🦉', '🦇', '🐺',
    '🐗', '🐴', '🦄', '🐝', '🐛', '🦋', '🐌', '🐞',
    '🐢', '🐍', '🦎', '🐙', '🦑', '🦀', '🐠', '🐟',
    '🐬', '🐳', '🦈', '🐊', '🦓', '🦒', '🐘', '🦏',
    '🌵', '🎄', '🌲', '🌳', '🌴', '🌱', '🌿', '☘️',
    '🍀', '🍁', '🍂', '🍃', '🌷', '🌸', '🌼', '🌻',
    '🌞', '🌝', '🌙', '⭐', '🌟', '✨', '⚡', '🔥',
    '🌈', '☀️', '⛅', '☁️', '🌧', '⛈', '❄️', '☃️',
    '🌊', '🌪', '🌫', '🌍', '🌎', '🌏',
  ]),
  EmojiSection('Food', '🍔', [
    '🍏', '🍎', '🍐', '🍊', '🍋', '🍌', '🍉', '🍇',
    '🍓', '🫐', '🍈', '🍒', '🍑', '🥭', '🍍', '🥥',
    '🥝', '🍅', '🍆', '🥑', '🥦', '🥬', '🥒', '🌶',
    '🌽', '🥕', '🥔', '🍠', '🥐', '🥯', '🍞', '🥖',
    '🧀', '🥚', '🍳', '🥞', '🧇', '🥓', '🍔', '🍟',
    '🍕', '🌭', '🥪', '🌮', '🌯', '🥙', '🍜', '🍝',
    '🍣', '🍱', '🍛', '🍚', '🍲', '🍦', '🍧', '🍨',
    '🍩', '🍪', '🎂', '🍰', '🧁', '🍫', '🍬', '🍭',
    '☕', '🍵', '🥤', '🧃', '🍺', '🍻', '🥂', '🍷',
    '🍹', '🍾', '🥛', '🍯',
  ]),
  EmojiSection('Sports', '⚽', [
    '⚽', '🏀', '🏈', '⚾', '🎾', '🏐', '🏉', '🎱',
    '🏓', '🏸', '🥅', '🏒', '🏑', '🥍', '🏏', '🏆',
    '🥇', '🥈', '🥉', '🎯', '🎮', '🕹', '🎲', '🎰',
    '🎳', '🎸', '🎹', '🎺', '🎻', '🥁', '🎤', '🎧',
    '🎬', '🎨', '🎪', '🎭', '🎟', '🎫', '🏅', '🎽',
    '🏋️', '🤸', '⛹️', '🤺', '🤾', '🏌️', '🏇', '🧘',
    '🏄', '🏊', '🤽', '🚴', '🚵', '🎿', '🏂', '🤼',
    '🥊', '🥋', '⛸', '🛹', '🪁', '🎿', '🏹', '🥌',
  ]),
  EmojiSection('Travel', '🚗', [
    '🚗', '🚕', '🚙', '🚌', '🚎', '🏎', '🚓', '🚑',
    '🚒', '🚐', '🚚', '🚛', '🚜', '🛴', '🚲', '🛵',
    '🏍', '🚨', '🚔', '🚍', '🚘', '🚖', '🚡', '🚠',
    '🚟', '🚃', '🚋', '🚞', '🚝', '🚄', '🚅', '🚈',
    '🚂', '🚆', '🚇', '🚊', '🚉', '✈️', '🛫', '🛬',
    '🛩', '💺', '🚁', '🚀', '🛸', '🚢', '⛵', '🛥',
    '🚤', '⛴', '🛳', '🗺', '🗿', '🗽', '🗼', '🏰',
    '🏯', '🏟', '🎡', '🎢', '🎠', '⛲', '⛱', '🏖',
    '🏝', '🌋', '⛰', '🏔', '🗻', '🏕', '🏠', '🏡',
    '🏢', '🏥', '🏦', '🏨', '🏪', '🏫', '🏬', '🏭',
    '⛩', '🕌', '⛪', '🕋', '🌁', '🌃', '🌉', '🌌',
    '🌆', '🌇', '🌅', '🌄', '🎑',
  ]),
  EmojiSection('Objects', '💡', [
    '📱', '💻', '⌨️', '🖥', '🖨', '🖱', '💽', '💾',
    '💿', '📀', '📷', '📸', '📹', '🎥', '📽', '📞',
    '☎️', '📟', '📠', '📺', '📻', '🎙', '🎚', '🎛',
    '⏰', '⏱', '⏲', '🕰', '⌚', '📡', '🔋', '🔌',
    '💡', '🔦', '🕯', '🧯', '🛢', '💸', '💵', '💰',
    '💳', '💎', '⚖️', '🔧', '🔨', '⚒', '🛠', '⛏',
    '🔩', '⚙️', '🧱', '⛓', '🧲', '🔫', '🔪', '🗡',
    '🛡', '🏺', '🔮', '📿', '🧿', '💈', '⚗️', '🔭',
    '🔬', '💊', '💉', '🩹', '🩺', '🚪', '🛏', '🛋',
    '🪑', '🚽', '🚿', '🛁', '🧴', '🧷', '🧹', '🧺',
    '🧻', '🧼', '🪒', '🧽', '📚', '📖', '📝', '✏️',
    '🖊', '🖋', '📌', '📍', '📎', '✂️', '📏', '📐',
    '🗂', '📁', '📂', '📅', '📆', '🗓', '📇', '📈',
    '📉', '📊', '📋', '🔖', '🔗', '🖇', '📦', '📫',
  ]),
  EmojiSection('Symbols', '⚡', [
    '✅', '❌', '❎', '✔️', '☑️', '🔴', '🟠', '🟡',
    '🟢', '🔵', '🟣', '⚫', '⚪', '🟤', '🔺', '🔻',
    '🔸', '🔹', '🔶', '🔷', '🔳', '🔲', '▪️', '▫️',
    '◼️', '◽', '◻️', '🟥', '🟧', '🟨', '🟩', '🟦',
    '🟪', '💥', '💢', '💤', '💨', '🎵', '🎶', '💲',
    '💱', '♻️', '⚠️', '🚫', '⛔', '📛', '🚭', '🚯',
    '🔞', '☢️', '☣️', '➕', '➖', '➗', '✖️', '♾️',
    '™️', '©️', '®️', '〰️', '➰', '➿', '🔚', '🔙',
    '🔛', '🔝', '🔜', '⏩', '⏪', '⏫', '⏬', '◀️',
    '▶️', '🔼', '🔽', '⏭', '⏮', '⏯', '🔀', '🔁',
    '🔂', '🔄', '🔃', '🆗', '🆕', '🆒', '🆓', '🆙',
    '🈵', '💯', '🔥', '✨', '🎉', '🎊', '🎈', '🎂',
  ]),
  EmojiSection('Flags', '🇮🇳', [
    '🇮🇳', '🇺🇸', '🇬🇧', '🇵🇰', '🇧🇩', '🇳🇵', '🇱🇰', '🇯🇵',
    '🇨🇳', '🇰🇷', '🇷🇺', '🇩🇪', '🇫🇷', '🇮🇹', '🇪🇸', '🇧🇷',
    '🇨🇦', '🇦🇺', '🇦🇪', '🇸🇦', '🇸🇬', '🇲🇾', '🇹🇭', '🇮🇩',
    '🇵🇭', '🇿🇦', '🇳🇬', '🇰🇪', '🇪🇬', '🇹🇷', '🇲🇽', '🇦🇷',
    '🇳🇱', '🇸🇪', '🇨🇭', '🇮🇪', '🇵🇹', '🇬🇷', '🇵🇱', '🇺🇦',
    '🇮🇱', '🇮🇷', '🇮🇶', '🇶🇦', '🇰🇼', '🇴🇲', '🇧🇭', '🇯🇴',
    '🇳🇿', '🇦🇹', '🇧🇪', '🇩🇰', '🇳🇴', '🇫🇮', '🇨🇿', '🇭🇺',
    '🏁', '🚩', '🎌', '🏴', '🏳️', '🏳️‍🌈',
  ]),
];

/// Opens the emoji sheet. Every tap on an emoji calls [onSend] straight away,
/// so the emoji goes out as a message - nothing is put in the text box.
Future<void> showEmojiPicker({
  required BuildContext context,
  required void Function(String emoji) onSend,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => EmojiPickerSheet(onSend: onSend),
  );
}

class EmojiPickerSheet extends StatefulWidget {
  const EmojiPickerSheet({super.key, required this.onSend});

  final void Function(String emoji) onSend;

  @override
  State<EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends State<EmojiPickerSheet> {
  int _section = 0;
  String? _sent;
  Timer? _sentTimer;

  @override
  void dispose() {
    _sentTimer?.cancel();
    super.dispose();
  }

  void _send(String emoji) {
    widget.onSend(emoji);
    setState(() => _sent = emoji);
    _sentTimer?.cancel();
    _sentTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _sent = null);
    });
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height * 0.62;

    return SafeArea(
      top: false,
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.black12,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 4),
              child: Row(
                children: [
                  const Text(
                    'Emojis',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _sent == null
                          ? const SizedBox.shrink()
                          : Row(
                              key: ValueKey(_sent),
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.check_circle,
                                  size: 15,
                                  color: Color(0xFF128C7E),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Sent $_sent',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF128C7E),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Done'),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Tap an emoji to send it as a message',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ),
            ),
            SizedBox(
              height: 42,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: emojiSections.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final section = emojiSections[index];
                  final selected = index == _section;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _section = index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOut,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.navy
                            : const Color(0xFFF1F4F9),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            section.icon,
                            style: const TextStyle(fontSize: 15),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            section.label,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selected ? Colors.white : AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 6),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 180),
                child: _EmojiGrid(
                  key: ValueKey(_section),
                  emojis: emojiSections[_section].emojis,
                  onTap: _send,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One section's emojis, each popping in one after another.
class _EmojiGrid extends StatefulWidget {
  const _EmojiGrid({super.key, required this.emojis, required this.onTap});

  final List<String> emojis;
  final void Function(String emoji) onTap;

  @override
  State<_EmojiGrid> createState() => _EmojiGridState();
}

class _EmojiGridState extends State<_EmojiGrid>
    with SingleTickerProviderStateMixin {
  /// The whole pop-in lasts this long: a stagger window plus one emoji's pop.
  static const int _staggerWindow = 520;
  static const int _popLength = 260;

  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _staggerWindow + _popLength),
    )..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final emojis = widget.emojis;
    final count = emojis.length;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final elapsed = _controller.value * (_staggerWindow + _popLength);
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 8,
            mainAxisSpacing: 2,
            crossAxisSpacing: 2,
          ),
          itemCount: count,
          itemBuilder: (context, index) {
            final delay = count <= 1 ? 0.0 : index * _staggerWindow / (count - 1);
            final t = ((elapsed - delay) / _popLength).clamp(0.0, 1.0);
            final scale = Curves.easeOutBack.transform(t);

            return Opacity(
              opacity: t,
              child: Transform.scale(
                scale: 0.4 + 0.6 * scale,
                child: TapBounce(
                  pressedScale: 1.35,
                  onTap: () => widget.onTap(emojis[index]),
                  child: Center(
                    child: Text(
                      emojis[index],
                      style: const TextStyle(fontSize: 26),
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
