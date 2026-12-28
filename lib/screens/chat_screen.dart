import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';
import '../widgets/message_bubble.dart';
import '../widgets/pop_in.dart';
import 'settings_screen.dart';

/// WhatsApp-style private chat.
///
/// Ticks:  ✓ sent  |  ✓✓ grey delivered  |  ✓✓ blue seen
/// Header: partner name + online / last seen, a refresh button, and the 3-dot
///         menu (room info, settings).
/// Disappearing: the database deletes ONE older message at a time - the oldest
/// message written by the other person that has already been seen - whenever a
/// new message arrives. Your own messages never delete each other, so a long
/// message stays on screen until the other person replies. A message that
/// vanishes fades out instead of blinking away.
/// Long-press a bubble: 5 emoji reactions + Delete.
/// Emoji button left of the text field opens the emoji pad.
class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.roomId, required this.roomCode});

  final String roomId;
  final String roomCode;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  String? _myId;
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  List<ChatMessage> _messages = const [];
  String _partnerName = 'Partner';
  DateTime? _partnerLastSeen;
  Timer? _partnerTimer;
  bool _appResumed = true;
  bool _sending = false;
  bool _loading = true;
  bool _refreshing = false;
  String? _loadError;

  /// Messages that just vanished: kept on screen for a moment so they can
  /// fade out, then dropped.
  final Map<String, ChatMessage> _vanishing = {};
  final List<Timer> _vanishTimers = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _myId = Supabase.instance.client.auth.currentUser?.id;

    _startWatching();
    _refreshPartner();
    _partnerTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _refreshPartner(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _partnerTimer?.cancel();
    for (final timer in _vanishTimers) {
      timer.cancel();
    }
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _appResumed = state == AppLifecycleState.resumed;
    if (_appResumed) _markReceivedAsRead();
  }

  void _startWatching() {
    _subscription?.cancel();
    _subscription = ChatService.watchMessages(widget.roomId).listen(
      _onMessages,
      onError: (Object error) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          if (_messages.isEmpty) {
            _loadError = ChatService.friendlyError(error);
          }
        });
      },
    );
  }

  /// Fire-and-forget write that never crashes the screen.
  Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (_) {
      // The next update will retry; the UI stays usable offline.
    }
  }

  void _toast(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(text), duration: const Duration(seconds: 3)),
      );
  }

  void _onMessages(List<Map<String, dynamic>> rows) {
    final list = rows.map(ChatMessage.fromMap).toList()
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    final nextIds = list.map((m) => m.id).toSet();

    final received = list.where((m) => m.senderId != _myId).toList();

    final toDeliver = received
        .where((m) => m.deliveredAt == null)
        .map((m) => m.id)
        .toList(growable: false);
    if (toDeliver.isNotEmpty) {
      _quietly(() => ChatService.markDelivered(toDeliver));
    }

    final toRead = received
        .where((m) => m.readAt == null)
        .map((m) => m.id)
        .toList(growable: false);
    if (toRead.isNotEmpty && _appResumed) {
      _quietly(() => ChatService.markRead(toRead));
    }

    // Messages that were on screen and are gone now: let them fade out first.
    for (final old in _messages) {
      if (!nextIds.contains(old.id) && !_vanishing.containsKey(old.id)) {
        _vanishing[old.id] = old;
        _scheduleVanishEnd(old.id);
      }
    }
    // A message that came back (a reaction change, a re-send) is not ghosted.
    _vanishing.removeWhere((id, _) => nextIds.contains(id));

    if (!mounted) return;
    setState(() {
      _messages = list;
      _loading = false;
      _loadError = null;
    });
    _scrollToBottom();
  }

  void _scheduleVanishEnd(String id) {
    final timer = Timer(const Duration(milliseconds: 480), () {
      if (!mounted) return;
      setState(() => _vanishing.remove(id));
    });
    _vanishTimers
      ..removeWhere((t) => !t.isActive)
      ..add(timer);
  }

  /// Manual refresh (the round arrow next to the 3-dot menu): reads the room
  /// once, then the live stream carries on as before.
  Future<void> _refreshChat() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final streamWasDown = _loadError != null;
    try {
      final rows = await ChatService.fetchMessages(widget.roomId);
      if (!mounted) return;
      _onMessages(rows);
      await _refreshPartner();
      if (streamWasDown) _startWatching();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_messages.isEmpty) {
          _loadError = ChatService.friendlyError(e);
        }
      });
      if (_messages.isNotEmpty) _toast('Check your internet connection.');
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _markReceivedAsRead() {
    final ids = _messages
        .where((m) => m.senderId != _myId && m.readAt == null)
        .map((m) => m.id)
        .toList(growable: false);
    if (ids.isEmpty) return;
    _quietly(() => ChatService.markRead(ids));
  }

  Future<void> _refreshPartner() async {
    try {
      final room = await ChatService.myRoom();
      if (!mounted || room == null) return;
      final name = (room['partner_name'] ?? '').toString().trim();
      setState(() {
        _partnerName = name.isEmpty ? 'Partner' : name;
        _partnerLastSeen = parseTime(room['partner_last_seen']);
      });
    } catch (_) {
      // Keep the last known status.
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);
    _input.clear();
    try {
      await ChatService.sendMessage(widget.roomId, text);
    } catch (e) {
      if (!mounted) return;
      _input.text = text;
      _toast('Message not sent. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // --------------------------------------------------------------- emoji --

  /// The five reactions shown when a message is long-pressed.
  static const List<String> _reactionEmojis = ['❤️', '😂', '😮', '😢', '👍'];

  /// Emojis in the pad that opens from the button left of the text field.
  static const List<String> _emojiPad = [
    '😀',
    '😁',
    '😂',
    '🤣',
    '😊',
    '😍',
    '🥰',
    '😘',
    '😎',
    '🤔',
    '😅',
    '😭',
    '😡',
    '🥺',
    '😴',
    '🙏',
    '👍',
    '👎',
    '👌',
    '🤝',
    '👏',
    '💪',
    '❤️',
    '💔',
    '🔥',
    '🎉',
    '✅',
    '💯',
    '✨',
    '😉',
    '😋',
    '🤗',
    '😜',
    '🥳',
    '😇',
    '😬',
    '🤫',
    '🤩',
    '😌',
    '😢',
    '😱',
    '😤',
    '🤤',
    '🤷',
    '🙈',
    '👀',
    '🌙',
    '☀️',
  ];

  /// Long-press on a bubble: five emoji reactions + Delete message.
  Future<void> _showMessageActions(ChatMessage message) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black12,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    for (var i = 0; i < _reactionEmojis.length; i++)
                      PopIn(
                        delay: Duration(milliseconds: 45 * i),
                        child: TapBounce(
                          onTap: () {
                            Navigator.of(sheetContext).pop();
                            final emoji = _reactionEmojis[i];
                            _setReaction(
                              message,
                              message.reaction == emoji ? null : emoji,
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: message.reaction == _reactionEmojis[i]
                                  ? const Color(0xFFE7F3EE)
                                  : Colors.transparent,
                            ),
                            child: Text(
                              _reactionEmojis[i],
                              style: const TextStyle(fontSize: 30),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const Divider(height: 26),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.red,
                  ),
                  title: const Text(
                    'Delete message',
                    style: TextStyle(color: AppColors.red),
                  ),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    _deleteMessage(message);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _setReaction(ChatMessage message, String? emoji) async {
    try {
      await ChatService.setReaction(message.id, emoji);
    } catch (e) {
      _toast('Could not add the reaction. Check your internet connection.');
    }
  }

  Future<void> _deleteMessage(ChatMessage message) async {
    try {
      await ChatService.deleteMessage(message.id);
    } catch (e) {
      _toast('Could not delete the message. Check your internet connection.');
    }
  }

  /// Emoji pad: tapping an emoji adds it to the message box.
  Future<void> _openEmojiPicker() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Tap an emoji to add it to your message',
                        style: TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ),
                    TextButton(
                      onPressed: () => Navigator.of(sheetContext).pop(),
                      child: const Text('Done'),
                    ),
                  ],
                ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 300),
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 8,
                          mainAxisSpacing: 2,
                          crossAxisSpacing: 2,
                        ),
                    itemCount: _emojiPad.length,
                    itemBuilder: (context, index) {
                      final emoji = _emojiPad[index];
                      return PopIn(
                        delay: Duration(milliseconds: (index % 16) * 18),
                        duration: const Duration(milliseconds: 320),
                        child: TapBounce(
                          pressedScale: 1.35,
                          onTap: () {
                            final text = _input.text + emoji;
                            _input.value = TextEditingValue(
                              text: text,
                              selection: TextSelection.collapsed(
                                offset: text.length,
                              ),
                            );
                          },
                          child: Center(
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openSettings() async {
    final leftRoom = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            SettingsScreen(uid: _myId ?? '', roomCode: widget.roomCode),
      ),
    );
    if (leftRoom == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  void _showRoomInfo() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Room info'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Room code: ${widget.roomCode}',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'Only 2 people can be in this room.',
                style: TextStyle(fontSize: 13, color: Colors.black54),
              ),
              const SizedBox(height: 14),
              const Text(
                'Ticks',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              _legend(
                Icons.check,
                AppColors.tickGrey,
                'Sent - it left your phone',
              ),
              _legend(
                Icons.done_all,
                AppColors.tickGrey,
                "Delivered - your partner's phone received it",
              ),
              _legend(
                Icons.done_all,
                AppColors.tickBlue,
                'Seen - your partner opened the chat',
              ),
              const SizedBox(height: 14),
              const Text(
                'Disappearing messages',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              const Text(
                'When a new message arrives, ONE older message that the other '
                'person has already seen is deleted silently - the oldest one. '
                'Your own messages never delete each other, so a long message '
                'stays until the other person replies. Unseen messages are never '
                'deleted. Long-press a message for emoji reactions or Delete.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                  height: 1.35,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Widget _legend(IconData icon, Color color, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// What is on screen: the live messages plus the ones still fading out.
  List<ChatMessage> get _display {
    if (_vanishing.isEmpty) return _messages;
    final all = [..._messages, ..._vanishing.values]
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return all;
  }

  @override
  Widget build(BuildContext context) {
    final online = isOnline(_partnerLastSeen);

    return Scaffold(
      backgroundColor: AppColors.chatBg,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Stack(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.blue,
                  child: Text(
                    _partnerName.isNotEmpty
                        ? _partnerName[0].toUpperCase()
                        : 'P',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (online)
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: const Color(0xFF25D366),
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.navy, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _partnerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    lastSeenText(_partnerLastSeen),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: online
                          ? const Color(0xFF7CF2A0)
                          : Colors.white.withValues(alpha: 0.75),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _refreshing ? null : _refreshChat,
            icon: _refreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.refresh),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: (value) {
              if (value == 'info') _showRoomInfo();
              if (value == 'settings') _openSettings();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'info',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.info_outline),
                  title: Text('Room info'),
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.settings_outlined),
                  title: Text('Settings'),
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(child: _buildMessages()),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_loadError != null && _messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 46,
                color: Colors.black26,
              ),
              const SizedBox(height: 12),
              const Text(
                'Check your internet connection',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _refreshing ? null : _refreshChat,
                icon: _refreshing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.navy,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (_messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 44, color: Colors.black26),
              const SizedBox(height: 12),
              Text(
                'No messages yet. Say hi to $_partnerName.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 15, color: Colors.black54),
              ),
              const SizedBox(height: 8),
              const Text(
                'Messages vanish once both of you have seen them and a new message is sent.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: Colors.black38),
              ),
            ],
          ),
        ),
      );
    }

    final display = _display;

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 10),
      itemCount: display.length + 1,
      findChildIndexCallback: (key) {
        if (key is! ValueKey<String>) return null;
        final i = display.indexWhere((m) => m.id == key.value);
        return i < 0 ? null : i + 1;
      },
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF3CD),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Messages vanish one at a time after both of you have seen them. Long-press a message for reactions or Delete.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF6B5400)),
                ),
              ),
            ),
          );
        }

        final i = index - 1;
        final message = display[i];
        final vanishing = _vanishing.containsKey(message.id);
        final showDay =
            i == 0 || !_sameDay(display[i - 1].createdAt, message.createdAt);

        return MessageBubble(
          key: ValueKey(message.id),
          message: message,
          isMe: message.senderId == _myId,
          showDayBefore: showDay,
          vanishing: vanishing,
          onLongPress: vanishing
              ? null
              : () => _showMessageActions(message),
        );
      },
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      top: false,
      child: Container(
        color: AppColors.chatBg,
        padding: const EdgeInsets.fromLTRB(4, 4, 8, 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              tooltip: 'Emoji',
              onPressed: _openEmojiPicker,
              icon: const Icon(Icons.emoji_emotions_outlined),
              color: AppColors.tickGrey,
            ),
            Expanded(
              child: TextField(
                controller: _input,
                minLines: 1,
                maxLines: 5,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _send(),
                decoration: InputDecoration(
                  hintText: 'Message',
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              width: 46,
              height: 46,
              child: IconButton(
                onPressed: _sending ? null : _send,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.chatGreen,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: AppColors.chatGreen.withValues(
                    alpha: 0.4,
                  ),
                ),
                icon: const Icon(Icons.send_rounded),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
