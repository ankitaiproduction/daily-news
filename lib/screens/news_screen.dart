import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/theme.dart';
import '../core/utils.dart';
import '../models/news_item.dart';
import '../services/news_service.dart';
import '../widgets/app_menu_button.dart';
import '../widgets/live_badge.dart';
import '../widgets/news_card.dart';
import '../widgets/update_dialog.dart';
import 'pin_screen.dart';
import 'room_gate_screen.dart';

/// Main screen: live news from India.
/// Long-press the centred title "Daily News" to reach the hidden chat.
///
/// Refreshing rules:
///   * pull down anywhere on the list, or tap the refresh icon in the top bar;
///   * the newest request always wins, an older one is thrown away;
///   * a failed refresh never empties the screen - the stories already on
///     screen stay, and the person is simply told to check the internet.
class NewsScreen extends StatefulWidget {
  const NewsScreen({super.key, required this.uid});

  final String uid;

  @override
  State<NewsScreen> createState() => _NewsScreenState();
}

class _NewsScreenState extends State<NewsScreen> with WidgetsBindingObserver {
  final NewsService _news = NewsService();

  int _categoryIndex = 0;
  int _listVersion = 0;
  int _requestId = 0;

  List<NewsItem> _items = const [];
  bool _loading = true;
  bool _refreshing = false;
  bool _offline = false;
  DateTime? _updatedAt;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Whatever was downloaded last time shows up instantly.
    final cached = NewsService.cachedFor(NewsService.categories[_categoryIndex]);
    if (cached != null && cached.items.isNotEmpty) {
      _items = cached.items;
      _updatedAt = cached.updatedAt;
      _loading = false;
    }

    _load();
    _startTimer();

    // Quietly look for a newer APK on GitHub once the screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) checkForUpdate(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Back in the app: pick up anything new straight away.
      _startTimer();
      _load(silent: true);
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    // "Live": refresh quietly every 60 seconds while the screen is open.
    _timer = Timer.periodic(
      const Duration(seconds: 60),
      (_) => _load(silent: true),
    );
  }

  Future<void> _load({bool silent = false, bool force = false}) async {
    final requestId = ++_requestId;
    final category = NewsService.categories[_categoryIndex];

    if (!silent) {
      setState(() {
        _refreshing = true;
        if (_items.isEmpty) _loading = true;
      });
    }

    NewsFeedResult result;
    try {
      result = await _news.fetch(category, force: force);
    } catch (_) {
      result = const NewsFeedResult(items: [], updatedAt: null, fresh: false);
    }

    // A newer request started while this one was on the way - drop this one.
    if (!mounted || requestId != _requestId) return;

    final got = result.items;
    setState(() {
      _refreshing = false;
      _loading = false;
      if (got.isNotEmpty) {
        _items = got;
        _updatedAt = result.updatedAt ?? DateTime.now();
        _offline = false;
      } else {
        // Keep the stories that are already on screen.
        _offline = true;
      }
    });

    if (!silent && got.isEmpty && _items.isNotEmpty) {
      _toast('Check your internet connection.');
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

  void _selectCategory(int index) {
    if (index == _categoryIndex) return;
    final category = NewsService.categories[index];
    final cached = NewsService.cachedFor(category);
    setState(() {
      _categoryIndex = index;
      _listVersion++;
      _items = cached?.items ?? const [];
      _updatedAt = cached?.updatedAt;
      _offline = false;
      _loading = _items.isEmpty;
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
      if (!opened && mounted) _toast('Could not open this story.');
    } catch (_) {
      if (mounted) _toast('Could not open this story.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Scaffold(
      backgroundColor: p.page,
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
            onPressed: _refreshing ? null : () => _load(force: true),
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
          const AppMenuButton(),
        ],
      ),
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              switchInCurve: Curves.easeOut,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    final p = AppPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [p.headerTop, p.headerBottom],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.brightness == Brightness.dark ? 0.35 : 0.2),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [_buildLiveStrip(), _buildCategoryChips()],
      ),
    );
  }

  Widget _buildLiveStrip() {
    final updated = _updatedAt == null
        ? 'India news, updating'
        : 'Updated ${clockTime(_updatedAt!)}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 12, 12),
      child: Row(
        children: [
          const LiveBadge(),
          const SizedBox(width: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: Text(
                updated,
                key: ValueKey(updated),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
          if (_offline)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_off_rounded, size: 13, color: Colors.white),
                  SizedBox(width: 4),
                  Text(
                    'Check internet',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            )
          else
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
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        itemCount: NewsService.categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final selected = index == _categoryIndex;
          final label = NewsService.categories[index].label;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _selectCategory(index),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected
                    ? AppColors.live
                    : Colors.white.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: AppColors.live.withValues(alpha: 0.35),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody() {
    final p = AppPalette.of(context);

    if (_loading && _items.isEmpty) return const _NewsSkeleton();

    if (_items.isEmpty) {
      return RefreshIndicator(
        key: const ValueKey('news-empty'),
        onRefresh: () => _load(force: true),
        color: p.button,
        backgroundColor: p.card,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 110),
            Icon(Icons.wifi_off_rounded, size: 52, color: p.muted),
            const SizedBox(height: 14),
            Text(
              'Check your internet connection',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: p.ink,
              ),
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Text(
                'Pull down to refresh, or tap the button below.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: p.sub),
              ),
            ),
            const SizedBox(height: 18),
            Center(
              child: FilledButton.icon(
                onPressed: _refreshing ? null : () => _load(force: true),
                icon: _refreshing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh),
                label: const Text('Refresh'),
                style: FilledButton.styleFrom(
                  backgroundColor: p.button,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      key: ValueKey('news-list-$_categoryIndex-$_listVersion'),
      onRefresh: () => _load(force: true),
      color: p.button,
      backgroundColor: p.card,
      displacement: 36,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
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

/// Placeholder cards shown while the first load is on its way.
class _NewsSkeleton extends StatelessWidget {
  const _NewsSkeleton();

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      builder: (context, value, child) =>
          Opacity(opacity: value, child: child),
      child: ListView.separated(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 28),
        itemCount: 6,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, _) => const _SkeletonCard(),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  Widget _bar(Color tone, double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tone,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final tone = p.skeleton;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: tone,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(width: 8),
              _bar(tone, 90, 10),
            ],
          ),
          const SizedBox(height: 12),
          _bar(tone, double.infinity, 14),
          const SizedBox(height: 8),
          _bar(tone, 210, 14),
          const SizedBox(height: 12),
          _bar(tone, double.infinity, 10),
          const SizedBox(height: 6),
          _bar(tone, 150, 10),
        ],
      ),
    );
  }
}
