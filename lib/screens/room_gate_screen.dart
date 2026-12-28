import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/theme.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

/// After the PIN: create a room, join one with a code, or wait for the partner.
class RoomGateScreen extends StatefulWidget {
  const RoomGateScreen({super.key, required this.uid});

  final String uid;

  @override
  State<RoomGateScreen> createState() => _RoomGateScreenState();
}

class _RoomGateScreenState extends State<RoomGateScreen> {
  final TextEditingController _codeController = TextEditingController();

  bool _loading = true;
  bool _busy = false;
  bool _opening = false;
  String? _error;
  Map<String, dynamic>? _room;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _check(showSpinner: true);
  }

  @override
  void dispose() {
    _poll?.cancel();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _check({bool showSpinner = false}) async {
    if (showSpinner) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final room = await ChatService.myRoom();
      if (!mounted) return;

      if (room != null && room['partner_id'] != null) {
        _openChat(room);
        return;
      }

      setState(() {
        _room = room;
        _loading = false;
      });

      if (room != null) {
        _startPolling();
      } else {
        _stopPolling();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = ChatService.friendlyError(e);
      });
    }
  }

  void _openChat(Map<String, dynamic> room) {
    if (_opening) return;
    _opening = true;
    _stopPolling();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ChatScreen(
          roomId: room['room_id'].toString(),
          roomCode: (room['code'] ?? '').toString(),
        ),
      ),
    );
  }

  void _startPolling() {
    _poll ??= Timer.periodic(const Duration(seconds: 3), (_) => _check());
  }

  void _stopPolling() {
    _poll?.cancel();
    _poll = null;
  }

  Future<void> _createRoom() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ChatService.createRoom();
      await _check();
    } catch (e) {
      if (mounted) setState(() => _error = ChatService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _joinRoom() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length < 6) {
      setState(() => _error = 'Type the full 6-character room code.');
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ChatService.joinRoom(code);
      await _check();
    } catch (e) {
      if (mounted) setState(() => _error = ChatService.friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyCode(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Room code $code copied')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Private room')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _room != null ? _buildWaiting() : _buildCreateOrJoin(),
            ),
    );
  }

  Widget _buildCreateOrJoin() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Icon(Icons.lock_outline, size: 46, color: AppColors.navy),
        const SizedBox(height: 12),
        const Text(
          'A private room for two',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'One person creates the room and shares the 6-character code. '
          'The other person joins with that code. A room can never hold more than 2 members.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 26),
        FilledButton.icon(
          onPressed: _busy ? null : _createRoom,
          icon: const Icon(Icons.add),
          label: const Text('Create a new room'),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.navy,
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
        const SizedBox(height: 22),
        Row(
          children: [
            const Expanded(child: Divider()),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'or join with a code',
                style: TextStyle(
                  color: Colors.black.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
            ),
            const Expanded(child: Divider()),
          ],
        ),
        const SizedBox(height: 18),
        TextField(
          controller: _codeController,
          textCapitalization: TextCapitalization.characters,
          textAlign: TextAlign.center,
          maxLength: 6,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: 6,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
            LengthLimitingTextInputFormatter(6),
          ],
          decoration: const InputDecoration(
            hintText: 'ABC123',
            counterText: '',
          ),
          onSubmitted: (_) => _joinRoom(),
        ),
        const SizedBox(height: 12),
        FilledButton.tonal(
          onPressed: _busy ? null : _joinRoom,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
          child: const Text('Join room'),
        ),
        if (_error != null) ...[
          const SizedBox(height: 16),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.red,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        if (_busy) ...[
          const SizedBox(height: 18),
          const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }

  Widget _buildWaiting() {
    final code = (_room?['code'] ?? '').toString();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Icon(
          Icons.meeting_room_outlined,
          size: 46,
          color: AppColors.navy,
        ),
        const SizedBox(height: 12),
        const Text(
          'Your room code',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: Colors.black54),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.navy.withValues(alpha: 0.15)),
          ),
          child: Text(
            code,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w800,
              letterSpacing: 8,
              color: AppColors.navy,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: () => _copyCode(code),
          icon: const Icon(Icons.copy),
          label: const Text('Copy code'),
        ),
        const SizedBox(height: 22),
        const Text(
          'Share this code with your partner. On their phone: long-press the "Daily News" title, '
          'enter their PIN, choose "Join room" and type the code.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13.5, color: Colors.black54, height: 1.4),
        ),
        const SizedBox(height: 26),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(
              'Waiting for your partner to join…',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.black.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back to news'),
        ),
      ],
    );
  }
}
