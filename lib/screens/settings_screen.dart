import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/app_config.dart';
import '../core/theme.dart';
import '../services/chat_service.dart';
import '../services/session_service.dart';
import 'pin_screen.dart';

/// Reached from the chat's 3-dot menu -> Settings.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.uid, required this.roomCode});

  final String uid;
  final String roomCode;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _loadingName = true;
  bool _savingName = false;

  @override
  void initState() {
    super.initState();
    _loadName();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _loadName() async {
    try {
      final name = await SessionService.myName(widget.uid);
      if (!mounted) return;
      _nameController.text = name;
    } catch (_) {
      // Leave the field empty; the user can type a name and save.
    }
    if (mounted) setState(() => _loadingName = false);
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _saveName() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _snack('Type a name first.');
      return;
    }
    setState(() => _savingName = true);
    try {
      await SessionService.setName(widget.uid, name);
      _snack('Name saved. Your partner sees it in the chat header.');
    } catch (e) {
      _snack('Could not save. Check your internet connection.');
    } finally {
      if (mounted) setState(() => _savingName = false);
    }
  }

  Future<void> _changePin() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PinScreen(uid: widget.uid, flow: PinFlow.changePin),
      ),
    );
    if (changed == true) {
      _snack('PIN changed. The new PIN works right now.');
    }
  }

  Future<void> _copyCode() async {
    await Clipboard.setData(ClipboardData(text: widget.roomCode));
    _snack('Room code ${widget.roomCode} copied');
  }

  Future<void> _leaveRoom() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave room?'),
        content: const Text(
          'You will leave this private room and the chat will close. '
          'You can join the same room again later with the same code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await ChatService.leaveRoom();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      _snack('Could not leave. Check your internet connection.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionTitle('YOUR NAME'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Your partner sees this name at the top of the chat.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppPalette.of(context).sub,
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _nameController,
                    enabled: !_loadingName,
                    maxLength: 30,
                    decoration: const InputDecoration(hintText: 'Your name'),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      onPressed: _savingName ? null : _saveName,
                      child: Text(_savingName ? 'Saving…' : 'Save name'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('SECURITY'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.password),
                  title: const Text('Change PIN'),
                  subtitle: const Text(
                    'The 4-digit password that opens the hidden chat',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _changePin,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.meeting_room_outlined),
                  title: const Text('Room code'),
                  subtitle: Text(widget.roomCode),
                  trailing: const Icon(Icons.copy),
                  onTap: _copyCode,
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('ROOM'),
          Card(
            child: ListTile(
              leading: const Icon(Icons.logout, color: AppColors.red),
              title: const Text(
                'Leave room',
                style: TextStyle(color: AppColors.red),
              ),
              onTap: _leaveRoom,
            ),
          ),
          const SizedBox(height: 18),
          _sectionTitle('ABOUT'),
          const Card(
            child: ListTile(
              leading: Icon(Icons.newspaper),
              title: Text(AppConfig.appName),
              subtitle: Text(
                'Version ${AppConfig.appVersion}  ·  com.dailynews.msg',
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
          color: AppColors.blue,
        ),
      ),
    );
  }
}
