import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Like [ValueListenableBuilder], but only listens while its subtree is
/// active ([TickerMode] enabled). Rows on hidden tabs (kept alive by the
/// IndexedStack) therefore stop rebuilding on every tick, and read the
/// current value the moment they become visible again.
class LiveValueBuilder<T> extends StatefulWidget {
  final ValueListenable<T> valueListenable;
  final Widget Function(BuildContext context, T value) builder;

  const LiveValueBuilder({
    super.key,
    required this.valueListenable,
    required this.builder,
  });

  @override
  State<LiveValueBuilder<T>> createState() => _LiveValueBuilderState<T>();
}

class _LiveValueBuilderState<T> extends State<LiveValueBuilder<T>> {
  bool _listening = false;

  void _onChange() => setState(() {});

  void _sync() {
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_listening) {
      widget.valueListenable.addListener(_onChange);
      _listening = true;
    } else if (!active && _listening) {
      widget.valueListenable.removeListener(_onChange);
      _listening = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LiveValueBuilder<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.valueListenable != widget.valueListenable && _listening) {
      oldWidget.valueListenable.removeListener(_onChange);
      _listening = false;
    }
    _sync();
  }

  @override
  void dispose() {
    if (_listening) widget.valueListenable.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, widget.valueListenable.value);
}

/// [ListenableBuilder] that only listens while its subtree is active
/// (same rule as [LiveValueBuilder]).
class LiveListenableBuilder extends StatefulWidget {
  final Listenable listenable;
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;
  const LiveListenableBuilder({
    super.key,
    required this.listenable,
    required this.builder,
    this.child,
  });

  @override
  State<LiveListenableBuilder> createState() => _LiveListenableBuilderState();
}

class _LiveListenableBuilderState extends State<LiveListenableBuilder> {
  bool _listening = false;
  void _onChange() => setState(() {});

  void _sync() {
    final active = TickerMode.valuesOf(context).enabled;
    if (active && !_listening) {
      widget.listenable.addListener(_onChange);
      _listening = true;
    } else if (!active && _listening) {
      widget.listenable.removeListener(_onChange);
      _listening = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(LiveListenableBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.listenable != widget.listenable && _listening) {
      oldWidget.listenable.removeListener(_onChange);
      _listening = false;
    }
    _sync();
  }

  @override
  void dispose() {
    if (_listening) widget.listenable.removeListener(_onChange);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, widget.child);
}
