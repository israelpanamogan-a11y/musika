/// A filter tab: the label, the count, and whether it is the active one.
///
/// Used by the screens that narrow a list by status - My applications,
/// Invites, Discover music, My gigs and the gig board. Every tab owns its own
/// underline because the tabs can wrap onto several rows.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../theme/musika_theme.dart';

// Feel constants. Tune these in one place.
const double pressScale = 0.94;
const double releaseOvershoot = 1.04;
const double releaseKick = 2.0;
const double underlineHeight = 3;
const Duration underlineGrow = Duration(milliseconds: 260);
const Duration underlineShrink = Duration(milliseconds: 160);
const Duration pressDuration = Duration(milliseconds: 90);
const Duration releaseDuration = Duration(milliseconds: 180);
const Duration springSettleDuration = Duration(milliseconds: 130);
const double tabHorizontalPadding = 20;
const double tabTopPadding = 12;
const double tabBottomPadding = 10;
const double tabFocusRadius = 8;
const SpringDescription releaseSpring = SpringDescription(
  mass: 1,
  stiffness: 400,
  damping: 14,
);

class FilterPill extends StatefulWidget {
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback onTap;

  const FilterPill({
    super.key,
    required this.label,
    this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  State<FilterPill> createState() => _FilterPillState();
}

class _FilterPillState extends State<FilterPill>
    with TickerProviderStateMixin {
  late final AnimationController _underlineController;
  late final AnimationController _pressController;

  bool _pressed = false;
  bool _hover = false;
  bool _focused = false;

  /// True while the release spring is travelling to [releaseOvershoot].
  bool _springPhase = false;

  /// Set when the pointer leaves during a press, so the click is ignored.
  bool _ignoreTap = false;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  @override
  void initState() {
    super.initState();
    _underlineController = AnimationController(
      vsync: this,
      duration: underlineGrow,
      value: widget.selected ? 1 : 0,
    );
    _pressController = AnimationController(vsync: this, duration: pressDuration)
      ..value = 1.0;
    _pressController.addStatusListener(_onPressStatus);
  }

  @override
  void didUpdateWidget(covariant FilterPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selected == widget.selected) return;

    if (_reduceMotion) {
      _underlineController.value = widget.selected ? 1 : 0;
    } else if (widget.selected) {
      _underlineController.animateTo(
        1,
        duration: underlineGrow,
        curve: Curves.easeOutCubic,
      );
    } else {
      _underlineController.animateTo(
        0,
        duration: underlineShrink,
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  void dispose() {
    _underlineController.dispose();
    _pressController
      ..removeStatusListener(_onPressStatus)
      ..dispose();
    super.dispose();
  }

  /// The spring lands just above 1.0; a short ease settles it back.
  void _onPressStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed && _springPhase) {
      _springPhase = false;
      _pressController.animateTo(
        1.0,
        duration: springSettleDuration,
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _pressDown(TapDownDetails _) {
    _ignoreTap = false;
    setState(() => _pressed = true);
    if (_reduceMotion) return;
    _springPhase = false;
    _pressController.animateTo(
      pressScale,
      duration: pressDuration,
      curve: Curves.easeOut,
    );
  }

  void _release({required bool cancelled}) {
    if (!_pressed) return;
    setState(() => _pressed = false);

    if (_reduceMotion) {
      _springPhase = false;
      _pressController.value = 1.0;
      return;
    }

    if (cancelled) {
      // A cancelled press returns cleanly, with no overshoot.
      _springPhase = false;
      _pressController.animateTo(
        1.0,
        duration: releaseDuration,
        curve: Curves.easeOutCubic,
      );
      return;
    }

    _springPhase = true;
    _pressController.animateWith(
      SpringSimulation(
        releaseSpring,
        _pressController.value,
        releaseOvershoot,
        releaseKick,
      ),
    );
  }

  void _tapUp(TapUpDetails _) => _release(cancelled: false);
  void _tapCancel() => _release(cancelled: true);

  void _hoverChanged(bool hovering) {
    if (_hover != hovering) setState(() => _hover = hovering);
  }

  void _pointerExit(PointerExitEvent _) {
    _hoverChanged(false);
    if (_pressed) {
      // The pointer left while held: undo the press and suppress the click.
      _ignoreTap = true;
      _release(cancelled: true);
    }
  }

  void _tap() {
    if (_ignoreTap) {
      _ignoreTap = false;
      return;
    }
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final reduce = _reduceMotion;
    final ink = widget.selected ? MusikaColors.accent : MusikaColors.text;
    final baseline = widget.selected
        ? MusikaColors.border
        : (_hover ? MusikaColors.muted2 : MusikaColors.border);
    final textDuration = reduce
        ? Duration.zero
        : (widget.selected ? underlineGrow : underlineShrink);

    final tab = Stack(
      children: [
        Padding(
          // The underline and focus ring are positioned below, so this padding
          // is the whole clickable tab and never changes size.
          padding: const EdgeInsets.fromLTRB(
            tabHorizontalPadding,
            tabTopPadding,
            tabHorizontalPadding,
            tabBottomPadding,
          ),
          child: AnimatedBuilder(
            animation: _pressController,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedDefaultTextStyle(
                  duration: textDuration,
                  curve: Curves.easeOutCubic,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: ink,
                  ),
                  child: Text(widget.label),
                ),
                // The reference only prints a count once there is something to
                // count, so an empty filter stays quiet.
                if (widget.count != null && widget.count! > 0) ...[
                  const SizedBox(width: 7),
                  Text(
                    '${widget.count}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: widget.selected
                          ? MusikaColors.accent
                          : MusikaColors.muted,
                    ),
                  ),
                ],
              ],
            ),
            // Only the label scales; the baseline and underline stay put.
            builder: (context, child) => Transform.scale(
              scale: reduce ? 1.0 : _pressController.value,
              child: child,
            ),
          ),
        ),
        // Quiet baseline under every tab.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 1,
          child: ColoredBox(color: baseline),
        ),
        // The selected tab's own green underline, growing from its centre.
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: underlineHeight,
          child: AnimatedBuilder(
            animation: _underlineController,
            builder: (context, child) => Align(
              alignment: Alignment.center,
              child: FractionallySizedBox(
                widthFactor: _underlineController.value.clamp(0.0, 1.0),
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: MusikaColors.accent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
          ),
        ),
        // Foreground focus ring: a 2 px outline that never changes the size.
        if (_focused)
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(tabFocusRadius),
                  border: Border.all(
                    color: MusikaColors.accent,
                    width: 2,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    return Semantics(
      selected: widget.selected,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => _hoverChanged(true),
        onExit: _pointerExit,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: _tap,
            onTapDown: _pressDown,
            onTapUp: _tapUp,
            onTapCancel: _tapCancel,
            onFocusChange: (value) => setState(() => _focused = value),
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tabFocusRadius),
            ),
            splashFactory: NoSplash.splashFactory,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            focusColor: Colors.transparent,
            child: tab,
          ),
        ),
      ),
    );
  }
}
