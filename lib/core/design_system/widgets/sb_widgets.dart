import 'package:flutter/material.dart';
import 'package:societybox/core/design_system/app_theme.dart';

/// Standard rounded Material 3 card used across Society Box modules.
class SbCard extends StatelessWidget {
  const SbCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(SbSpacing.lg),
    this.onTap,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final card = Card(
      color: color,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
    return card;
  }
}

/// Compact pill badge for statuses such as Approved, Pending, Overdue, Active.
class SbStatusBadge extends StatelessWidget {
  const SbStatusBadge({
    super.key,
    required this.label,
    required this.color,
  });

  final String label;
  final Color color;

  factory SbStatusBadge.fromStatus(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
      case 'active':
      case 'completed':
      case 'paid':
      case 'returned':
      case 'available':
        return SbStatusBadge(label: status.toUpperCase(), color: Colors.green);
      case 'pending':
      case 'maybe':
      case 'reserved':
      case 'voting':
      case 'interest':
        return SbStatusBadge(label: status.toUpperCase(), color: Colors.orange);
      case 'rejected':
      case 'overdue':
      case 'lost':
      case 'damaged':
      case 'cancelled':
      case 'suspended':
        return SbStatusBadge(label: status.toUpperCase(), color: Colors.red);
      default:
        return SbStatusBadge(label: status.toUpperCase(), color: Colors.blueGrey);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
      ),
    );
  }
}

/// Section header with optional trailing action.
class SbSectionHeader extends StatelessWidget {
  const SbSectionHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Skeleton loading list for async states.
class SbSkeletonList extends StatelessWidget {
  const SbSkeletonList({super.key, this.itemCount = 4});

  final int itemCount;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surfaceContainerHighest;
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: itemCount,
      separatorBuilder: (_, _) => const SizedBox(height: SbSpacing.md),
      itemBuilder: (context, index) {
        return SbCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 16,
                width: 180,
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              const SizedBox(height: SbSpacing.sm),
              Container(
                height: 12,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: surface.withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Consistent empty state view.
class SbEmptyState extends StatelessWidget {
  const SbEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SbSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: scheme.primaryContainer,
              child: Icon(icon, size: 32, color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: SbSpacing.lg),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: SbSpacing.sm),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: SbSpacing.lg),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Consistent error state with retry action.
class SbErrorState extends StatelessWidget {
  const SbErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return SbEmptyState(
      icon: Icons.error_outline_rounded,
      title: 'Something went wrong',
      message: message,
      actionLabel: onRetry != null ? 'Retry' : null,
      onAction: onRetry,
    );
  }
}

/// Maps module icon names from ModuleRegistry to Material Icons.
IconData resolveModuleIcon(String iconName) {
  switch (iconName) {
    case 'menu_book':
      return Icons.menu_book_rounded;
    case 'sports_tennis':
      return Icons.sports_tennis_rounded;
    case 'event_available':
      return Icons.event_available_rounded;
    case 'shopping_bag':
      return Icons.shopping_bag_rounded;
    default:
      return Icons.widgets_rounded;
  }
}
