import 'package:flutter/widgets.dart';

import '../features/settings/feed_settings.dart';
import '../features/trading/portfolio.dart';
import '../features/watchlist/watchlist_controller.dart';
import '../market/market_feed.dart';

/// Makes the app-wide services available to the widget tree.
///
/// The services themselves are long-lived and never replaced, so lookups don't
/// register a rebuild dependency; widgets listen to the specific notifiers
/// they care about instead (one quote, the portfolio, etc.).
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.feed,
    required this.watchlists,
    required this.portfolio,
    required this.feedSettings,
    required super.child,
  });

  final MarketFeed feed;
  final WatchlistController watchlists;
  final Portfolio portfolio;
  final FeedSettings feedSettings;

  static AppScope of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope not found in context');
    return scope!;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => false;
}
