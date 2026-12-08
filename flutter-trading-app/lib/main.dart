import 'package:flutter/material.dart';

import 'app/app_scope.dart';
import 'app/home_shell.dart';
import 'app/theme.dart';
import 'core/storage.dart';
import 'features/settings/feed_settings.dart';
import 'features/trading/portfolio.dart';
import 'features/watchlist/watchlist_controller.dart';
import 'features/watchlist/watchlist_repository.dart';
import 'market/market_feed.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await PrefsStore.open();
  final feed = MarketFeed();
  final settings = FeedSettings(store, feed);
  final watchlists = WatchlistController(WatchlistRepository(store));
  final portfolio = Portfolio(store, feed);
  feed.start();

  runApp(TradingApp(feed: feed, watchlists: watchlists, portfolio: portfolio, feedSettings: settings));
}

class TradingApp extends StatefulWidget {
  const TradingApp({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required this.feedSettings,
  });

  final MarketFeed feed;
  final WatchlistController watchlists;
  final Portfolio portfolio;
  final FeedSettings feedSettings;

  @override
  State<TradingApp> createState() => _TradingAppState();
}

class _TradingAppState extends State<TradingApp> with WidgetsBindingObserver {
  bool _pausedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// No point ticking while nobody can see it; resume immediately on return.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final feed = widget.feed;
    if (state == AppLifecycleState.paused && feed.isRunning) {
      feed.pause();
      _pausedByLifecycle = true;
    } else if (state == AppLifecycleState.resumed && _pausedByLifecycle) {
      feed.start();
      _pausedByLifecycle = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      feed: widget.feed,
      watchlists: widget.watchlists,
      portfolio: widget.portfolio,
      feedSettings: widget.feedSettings,
      child: MaterialApp(
        title: 'Trading App',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
