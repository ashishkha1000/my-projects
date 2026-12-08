import 'package:flutter/material.dart';

import '../../app/app_scope.dart';
import '../../app/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/live_quote.dart';
import '../settings/settings_screen.dart';
import '../trading/models.dart';
import '../trading/order_ticket_screen.dart';
import 'stock_picker_sheet.dart';
import 'watchlist.dart';
import 'watchlist_controller.dart';

class WatchlistScreen extends StatelessWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final selected = controller.selected;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              if (selected != null) _WatchlistMenu(controller: controller, watchlist: selected),
              const SettingsButton(),
            ],
          ),
          body: Column(
            children: [
              _WatchlistTabs(controller: controller),
              const Divider(height: 1),
              Expanded(
                child: selected == null
                    ? EmptyState(
                        icon: Icons.playlist_add,
                        title: 'No watchlists yet',
                        message: 'Create a watchlist to track the stocks you care about.',
                        actionLabel: 'Create watchlist',
                        onAction: () => _createWatchlist(context, controller),
                      )
                    : _WatchlistBody(controller: controller, watchlist: selected),
              ),
            ],
          ),
          floatingActionButton: selected == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => showStockPicker(context, controller, selected),
                  icon: const Icon(Icons.add),
                  label: const Text('Add stocks'),
                ),
        );
      },
    );
  }
}

class _WatchlistTabs extends StatelessWidget {
  const _WatchlistTabs({required this.controller});
  final WatchlistController controller;

  @override
  Widget build(BuildContext context) {
    final selected = controller.selected;
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        children: [
          for (final w in controller.watchlists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('${w.name} (${w.symbols.length})'),
                selected: w.id == selected?.id,
                onSelected: (_) => controller.select(w.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            onPressed: () => _createWatchlist(context, controller),
          ),
        ],
      ),
    );
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.controller, required this.watchlist});
  final WatchlistController controller;
  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    if (watchlist.symbols.isEmpty) {
      return EmptyState(
        icon: Icons.bookmark_add_outlined,
        title: '"${watchlist.name}" is empty',
        message: 'Add stocks to see their live prices here.',
        actionLabel: 'Add stocks',
        onAction: () => showStockPicker(context, controller, watchlist),
      );
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorder: (from, to) => controller.reorder(watchlist.id, from, to),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        // Keyed by watchlist + symbol: after a reorder each row keeps its own
        // element/state and its own price subscription.
        return Dismissible(
          key: ValueKey('${watchlist.id}/$symbol'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            color: MarketColors.down.withOpacity(0.85),
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          onDismissed: (_) {
            controller.removeSymbol(watchlist.id, symbol);
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                content: Text('$symbol removed from ${watchlist.name}'),
                action: SnackBarAction(label: 'Undo', onPressed: () => _undoRemove(symbol, index)),
              ));
          },
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QuoteRow(
                symbol: symbol,
                onTap: () => openOrderTicket(context, symbol: symbol, side: OrderSide.buy),
                trailing: ReorderableDragStartListener(
                  index: index,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Icon(Icons.drag_indicator, color: MarketColors.muted),
                  ),
                ),
              ),
              const Divider(height: 1, indent: 16),
            ],
          ),
        );
      },
    );
  }

  void _undoRemove(String symbol, int index) {
    final current = controller.watchlists.where((w) => w.id == watchlist.id).firstOrNull;
    if (current == null || current.symbols.contains(symbol)) return;
    controller.addSymbol(watchlist.id, symbol);
    final from = current.symbols.length; // it was appended at the end
    controller.reorder(watchlist.id, from, index.clamp(0, from));
  }
}

class _WatchlistMenu extends StatelessWidget {
  const _WatchlistMenu({required this.controller, required this.watchlist});
  final WatchlistController controller;
  final Watchlist watchlist;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Watchlist options',
      icon: const Icon(Icons.more_vert),
      onSelected: (value) async {
        switch (value) {
          case 'new':
            await _createWatchlist(context, controller);
          case 'rename':
            final name = await promptForText(context,
                title: 'Rename watchlist',
                initial: watchlist.name,
                confirm: 'Rename',
                validate: (v) => _nameError(() => controller.rename(watchlist.id, v)));
            if (name != null && context.mounted) showSnack(context, 'Renamed to "$name"');
          case 'delete':
            final ok = await confirm(context,
                title: 'Delete "${watchlist.name}"?',
                message: 'This removes the watchlist and its ${watchlist.symbols.length} stock(s). '
                    'Your holdings are not affected.',
                confirmLabel: 'Delete');
            if (ok) controller.delete(watchlist.id);
        }
      },
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'new', child: ListTile(leading: Icon(Icons.add), title: Text('New watchlist'))),
        PopupMenuItem(value: 'rename', child: ListTile(leading: Icon(Icons.edit_outlined), title: Text('Rename'))),
        PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_outline), title: Text('Delete'))),
      ],
    );
  }
}

Future<void> _createWatchlist(BuildContext context, WatchlistController controller) async {
  final name = await promptForText(
    context,
    title: 'New watchlist',
    hint: 'e.g. Long term',
    confirm: 'Create',
    validate: (v) => _nameError(() => controller.create(v)),
  );
  if (name != null && context.mounted) showSnack(context, 'Created "$name"');
}

/// Runs [action]; returns its validation message, or null on success.
String? _nameError(void Function() action) {
  try {
    action();
    return null;
  } on WatchlistException catch (e) {
    return e.message;
  }
}
