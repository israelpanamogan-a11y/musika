/// Shared transitions for filter results.
///
/// Keeps the previous cards on screen while a new page loads, cross-fades to
/// the new results, settles the height, and staggers the first few cards in.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';
import 'musika_widgets.dart';

// Results transition feel. Tune these in one place.
const Duration fadeDuration = Duration(milliseconds: 320);
const double slideOffset = 10; // pixels, incoming list slides up
const Duration staggerDelay = Duration(milliseconds: 45);
const int maxStaggered = 6;
const Duration staggerItemDuration = Duration(milliseconds: 300);
const double staggerSlideOffset = 12; // pixels per card
const Duration sizeDuration = Duration(milliseconds: 300);
const Duration dimDuration = Duration(milliseconds: 180);
const double dimOpacity = 0.55;
const Duration slowLoadDelay = Duration(milliseconds: 120);
const Duration reduceFadeDuration = Duration(milliseconds: 120);

/// Fetches results and animates between loading, data, empty and error.
///
/// The caller keeps its filter tabs outside this widget, so they never move
/// or dim. Only the results area is transitioned.
class AnimatedResults<T> extends StatefulWidget {
  /// The request. A new future triggers a load while the old data stays.
  final Future<T>? future;

  /// Identifies the active filters and page. When it changes, the results
  /// cross-fade even if the data object is reused (client-side filters).
  final String resultsKey;

  /// Builds the loaded, empty or error state for a result.
  final Widget Function(BuildContext context, T data) builder;

  /// Builds the error state.
  final Widget Function(BuildContext context, Object error) errorBuilder;

  /// Used only to choose the switcher key; the builder still owns the empty
  /// view itself.
  final bool Function(T data) isEmpty;

  /// Called with every fresh result, so the screen can update its tab counts.
  final void Function(T data)? onData;

  final String loadingLabel;

  const AnimatedResults({
    super.key,
    required this.future,
    required this.resultsKey,
    required this.builder,
    required this.errorBuilder,
    required this.isEmpty,
    this.onData,
    this.loadingLabel = 'Loading…',
  });

  @override
  State<AnimatedResults<T>> createState() => _AnimatedResultsState<T>();
}

class _AnimatedResultsState<T> extends State<AnimatedResults<T>> {
  T? _data;
  Object? _error;
  bool _loading = false;
  bool _dataEmpty = false;
  bool _animateSize = false;
  bool _showSlowLoading = false;
  String? _dataKey;
  int _requestId = 0;
  Timer? _slowLoadTimer;

  /// Keeps the switcher alive when it first gains its AnimatedSize wrapper.
  final _switcherKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void didUpdateWidget(covariant AnimatedResults<T> oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.future != widget.future) {
      _listen();
      return;
    }

    // A client-side filter change reuses the same page: change the key so the
    // switcher cross-fades to the newly filtered view.
    if (oldWidget.resultsKey != widget.resultsKey && _data != null) {
      setState(() {
        _dataKey = widget.resultsKey;
        _dataEmpty = widget.isEmpty(_data as T);
      });
    }
  }

  @override
  void dispose() {
    _slowLoadTimer?.cancel();
    super.dispose();
  }

  void _listen() {
    final future = widget.future;
    final id = ++_requestId;
    _loading = true;
    _error = null;
    _slowLoadTimer?.cancel();

    if (future == null) {
      _loading = false;
      _showSlowLoading = false;
      return;
    }

    // Only dim after a load looks slow, so a fast response never dims. If a
    // previous slow load was already dimmed, stay dimmed through rapid filter
    // changes instead of brightening and dimming again.
    if (_data == null) {
      _showSlowLoading = false;
    } else if (!_showSlowLoading) {
      _slowLoadTimer = Timer(slowLoadDelay, () {
        if (mounted && _loading && id == _requestId) {
          setState(() => _showSlowLoading = true);
        }
      });
    }

    // Only the latest request may update the list. A slow earlier request is
    // ignored, so fast filter clicks cannot flash stale cards back.
    future.then<void>((data) {
      if (!mounted || id != _requestId) return;
      _slowLoadTimer?.cancel();
      final hadData = _data != null;
      widget.onData?.call(data);
      setState(() {
        _data = data;
        _dataKey = widget.resultsKey;
        _dataEmpty = widget.isEmpty(data);
        _loading = false;
        _showSlowLoading = false;
        _error = null;
        // The first list can take its full height immediately; only later
        // height changes need the settle. This also keeps the first cards
        // tappable while the entrance animation is still running.
        _animateSize = hadData;
      });
    }, onError: (Object error, StackTrace stack) {
      if (!mounted || id != _requestId) return;
      _slowLoadTimer?.cancel();
      setState(() {
        _loading = false;
        _showSlowLoading = false;
        _error = error;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final hasData = _data != null;
    final dimmed = _showSlowLoading && hasData;

    Widget child;
    String childKey;

    if (_error != null && !_loading) {
      child = widget.errorBuilder(context, _error!);
      childKey = 'error-${widget.resultsKey}';
    } else if (hasData) {
      child = AnimatedOpacity(
        // Keep the old cards visible but quiet while a slow page loads.
        opacity: dimmed ? dimOpacity : 1.0,
        duration: reduce ? Duration.zero : dimDuration,
        curve: Curves.easeOut,
        child: widget.builder(context, _data as T),
      );
      childKey = 'data-$_dataKey-$_dataEmpty';
    } else if (_loading) {
      child = LoadingView(label: widget.loadingLabel);
      childKey = 'loading-${widget.resultsKey}';
    } else {
      child = const SizedBox.shrink();
      childKey = 'empty-${widget.resultsKey}';
    }

    final switchDuration = reduce ? reduceFadeDuration : fadeDuration;

    final switcher = AnimatedSwitcher(
      // The key lets the switcher survive the first time it gains an
      // AnimatedSize wrapper, so later loads still cross-fade.
      key: _switcherKey,
      duration: switchDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeOutCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        clipBehavior: Clip.none,
        children: [
          ...previousChildren,
          ?currentChild,
        ],
      ),
      transitionBuilder: (child, animation) {
        if (reduce) {
          return FadeTransition(opacity: animation, child: child);
        }
        return FadeTransition(
          opacity: animation,
          child: AnimatedBuilder(
            animation: animation,
            child: child,
            // A fixed 10 px lift, independent of the list's height.
            builder: (context, child) => Transform.translate(
              offset: Offset(0, slideOffset * (1 - animation.value)),
              child: child,
            ),
          ),
        );
      },
      child: KeyedSubtree(
        key: ValueKey(childKey),
        child: child,
      ),
    );

    // The first results appear at full height immediately, so the cards are
    // tappable. Later list changes animate their height.
    final results = _animateSize && !reduce
        ? AnimatedSize(
            duration: sizeDuration,
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            child: switcher,
          )
        : switcher;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A reserved 2 px slot, so showing the loading line never moves the
        // cards or the filter tabs.
        SizedBox(
          height: 2,
          child: AnimatedOpacity(
            opacity: dimmed ? 1.0 : 0.0,
            duration: reduce ? Duration.zero : dimDuration,
            child: const DecoratedBox(
              decoration: BoxDecoration(color: MusikaColors.accent),
            ),
          ),
        ),
        results,
      ],
    );
  }
}

/// One card in the entrance stagger. The first [maxStaggered] cards start
/// [staggerDelay] apart; later cards all start together.
class StaggeredReveal extends StatefulWidget {
  final int index;
  final Widget child;

  const StaggeredReveal({
    super.key,
    required this.index,
    required this.child,
  });

  @override
  State<StaggeredReveal> createState() => _StaggeredRevealState();
}

class _StaggeredRevealState extends State<StaggeredReveal>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    final delay = widget.index < maxStaggered
        ? staggerDelay * widget.index
        : Duration.zero;
    final total = delay + staggerItemDuration;
    _controller = AnimationController(vsync: this, duration: total);
    final start = total.inMicroseconds == 0
        ? 0.0
        : delay.inMicroseconds / total.inMicroseconds;
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
    );
    _controller.forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.maybeOf(context)?.disableAnimations ?? false) {
      _controller.value = 1.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final card = RepaintBoundary(child: widget.child);
    if (reduce) return card;
    return FadeTransition(
      opacity: _animation,
      child: AnimatedBuilder(
        animation: _animation,
        child: card,
        // A fixed 12 px lift, independent of the card's height.
        builder: (context, child) => Transform.translate(
          offset: Offset(0, staggerSlideOffset * (1 - _animation.value)),
          child: child,
        ),
      ),
    );
  }
}
