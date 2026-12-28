import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/news_item.dart';
import '../services/news_service.dart';
import '../widgets/live_badge.dart';
import '../widgets/news_card.dart';
import 'pin_screen.dart';
import 'room_gate_screen.dart';

/// Main screen: live news from India.
/// Long-press the centred title "Daily News" to reach the hidden chat.
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> {
  final NewsService _news = NewsService();

  int _categoryIndex = 0;
  List<NewsItem> _items = const [];
  bool _loading = true;
  String? _error;
  DateTime? _updatedAt;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    // "Live": refresh quietly every 60 seconds.
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _load(silent: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = _items.isEmpty;
        _error = null;
      });
    }

    final category = NewsService.categories[_categoryIndex];
    try {
      final items = await _news.fetch(category);
      if (!mounted) return;
      setState(() {
        _items = items;
        _updatedAt = DateTime.now();
        _loading = false;
        _error = items.isEmpty
            ? 'Could not load news right now. Check your internet and pull down to retry.'
            : null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_items.isEmpty) {
          _error = 'Could not load news right now. Check your internet and pull down to retry.';
        }
      });
    }
  }

  void _selectCategory(int index) {
    if (index == _categoryIndex) return;
    setState(() {
      _categoryIndex = index;
      _items = const [];
      _loading = true;
      _error = null;
    });
    _load();
  }

  Future<void> _openHiddenChat() async {
    final unlocked = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => PinScreen(uid: widget.uid)));
    if (!mounted || unlocked != true) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => RoomGateScreen(uid: widget.uid)));
  }

  Future<void> _openArticle(NewsItem item) async {
    final uri = Uri.tryParse(item.link);
    if (uri == null) return;
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open this article link.')),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open this article link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        centerTitle: true,
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: _openHiddenChat,
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Text(
              'Daily News',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => _load(),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildLiveStrip(),
          _buildCategoryChips(),
          Expanded(child: _buildList()),
        ],
      ),
    );
  }

  Widget _buildLiveStrip() {
    return Container(
      width: double.infinity,
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Row(
        children: [
          const LiveBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _updatedAt == null
                  ? 'India news, updating'
                  : 'Updated ${clockTime(_updatedAt!)}',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            'INDIA',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return Container(
      color: AppColors.navy,
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        itemCount: NewsService.categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = index == _categoryIndex;
          final label = NewsService.categories[index].label;
          return GestureDetector(
            onTap: () => _selectCategory(index),
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.live
                    : Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null && _items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 120),
            const Icon(Icons.wifi_off, size: 48, color: Colors.black26),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: FilledButton(
                onPressed: () => _load(),
                child: const Text('Try again'),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 24),
        itemCount: _items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = _items[index];
          return NewsCard(item: item, onTap: () => _openArticle(item));
        },
      ),
    );
  }
}
