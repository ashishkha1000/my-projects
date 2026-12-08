import 'dart:async';

import 'package:flutter/widgets.dart';

/// Gives fast-changing content (live prices) a screen-reader label that
/// refreshes at most once per [interval], and hides the raw ticking text from
/// the semantics tree.
///
/// Without this, every tick changes the semantics tree. When an accessibility
/// service is attached (TalkBack, Switch Access, UI automation), Flutter then
/// sends a tree update to the platform for every frame with a tick. At stress
/// tick rates that saturates the Android UI thread and input stalls (ANR),
/// while visually the app looks fine.
class ThrottledSemantics extends StatefulWidget {
  const ThrottledSemantics({
    super.key,
    required this.listenable,
    required this.label,
    required this.child,
    this.interval = const Duration(seconds: 2),
  });

  final Listenable listenable;
  final String Function() label;
  final Widget child;
  final Duration interval;

  @override
  State<ThrottledSemantics> createState() => _ThrottledSemanticsState();
}

class _ThrottledSemanticsState extends State<ThrottledSemantics> {
  late String _label = widget.label();
  Timer? _pending;

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_onChange);
  }

  @override
  void didUpdateWidget(covariant ThrottledSemantics oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable) {
      oldWidget.listenable.removeListener(_onChange);
      widget.listenable.addListener(_onChange);
    }
    _label = widget.label();
  }

  void _onChange() {
    _pending ??= Timer(widget.interval, () {
      _pending = null;
      if (!mounted) return;
      final next = widget.label();
      if (next != _label) setState(() => _label = next);
    });
  }

  @override
  void dispose() {
    _pending?.cancel();
    widget.listenable.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _label,
      child: ExcludeSemantics(child: widget.child),
    );
  }
}
