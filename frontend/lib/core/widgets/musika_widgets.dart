import 'package:flutter/material.dart';

import '../theme/musika_theme.dart';

/// One standard loading spinner, reused everywhere.
class LoadingView extends StatelessWidget {
  final String label;
  const LoadingView({super.key, this.label = 'Loading…'});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(color: MusikaColors.green),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: MusikaColors.muted)),
          ]),
        ),
      );
}

/// One error message with retry, reused everywhere.
class ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  const ErrorView({super.key, required this.message, this.onRetry});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.error_outline, color: MusikaColors.red, size: 32),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: MusikaColors.text)),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              OutlinedButton(onPressed: onRetry, child: const Text('Retry')),
            ],
          ]),
        ),
      );
}

/// One empty-state widget, reused everywhere.
class EmptyView extends StatelessWidget {
  final String title;
  final String hint;
  final Widget? action;
  const EmptyView({super.key, required this.title, required this.hint, this.action});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.inbox_outlined, color: MusikaColors.muted2, size: 36),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: MusikaColors.text)),
            const SizedBox(height: 6),
            Text(hint, textAlign: TextAlign.center, style: const TextStyle(color: MusikaColors.muted)),
            if (action != null) ...[const SizedBox(height: 14), action!],
          ]),
        ),
      );
}

/// Pill status chip matching the old Flask badges (open/booked/completed/…).
class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip({super.key, required this.status});
  @override
  Widget build(BuildContext context) {
    Color fg;
    Color bg;
    switch (status.toLowerCase()) {
      case 'open':
      case 'accepted':
      case 'sent':
        fg = const Color(0xFF7CE8AB);
        bg = const Color(0x2235D97E);
        break;
      case 'booked':
      case 'pending':
        fg = const Color(0xFFF6C453);
        bg = const Color(0x22F5A524);
        break;
      case 'completed':
        fg = const Color(0xFF9DBFFB);
        bg = const Color(0x224F83F1);
        break;
      case 'rejected':
      case 'declined':
      case 'cancelled':
        fg = const Color(0xFFFF9296);
        bg = const Color(0x22E5484D);
        break;
      default:
        fg = MusikaColors.muted;
        bg = MusikaColors.panel;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999), border: Border.all(color: fg.withValues(alpha: 0.35))),
      child: Text(status.toUpperCase(), style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 0.06)),
    );
  }
}

/// Responsive helpers.
bool isPhone(BuildContext context) => MediaQuery.sizeOf(context).width < 640;

Widget pagePadding({required Widget child, double maxWidth = 1100}) => Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20), child: child),
      ),
    );
