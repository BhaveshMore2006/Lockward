import 'package:flutter/material.dart';

/// Wraps a vault list row with horizontal swipe gestures:
/// - Swipe right (`startToEnd`) triggers [onEdit] without removing the row.
/// - Swipe left (`endToStart`) asks [onDelete] for confirmation and deletion.
class SwipeablePasswordTile extends StatelessWidget {
  final Key itemKey;
  final VoidCallback onEdit;
  final Future<bool> Function() onDelete;
  final Widget child;

  const SwipeablePasswordTile({
    super.key,
    required this.itemKey,
    required this.onEdit,
    required this.onDelete,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: itemKey,
      direction: DismissDirection.horizontal,
      dismissThresholds: const {
        DismissDirection.startToEnd: 0.3,
        DismissDirection.endToStart: 0.3,
      },
      background: _buildSwipeActionBackground(
        alignment: Alignment.centerLeft,
        color: Theme.of(context).colorScheme.primary,
        icon: Icons.edit_outlined,
        label: 'Edit',
        iconFirst: true,
      ),
      secondaryBackground: _buildSwipeActionBackground(
        alignment: Alignment.centerRight,
        color: const Color(0xFFEF4444),
        icon: Icons.delete_outline_rounded,
        label: 'Delete',
        iconFirst: false,
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          onEdit();
          return false;
        }
        return onDelete();
      },
      child: child,
    );
  }

  Widget _buildSwipeActionBackground({
    required Alignment alignment,
    required Color color,
    required IconData icon,
    required String label,
    required bool iconFirst,
  }) {
    final children = iconFirst
        ? [
            Icon(icon, color: Colors.white, size: 22),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ]
        : [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, color: Colors.white, size: 22),
          ];

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      alignment: alignment,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: children,
      ),
    );
  }
}

/// Detects left-to-right and/or right-to-left horizontal swipes across
/// unclaimed space. Child [Dismissible] rows win the horizontal gesture arena
/// when dragged directly, leaving blank areas free to trigger swipe callbacks.
class HorizontalSwipeDetector extends StatefulWidget {
  final VoidCallback? onSwipeRight;
  final VoidCallback? onSwipeLeft;
  final HitTestBehavior behavior;
  final Widget child;

  const HorizontalSwipeDetector({
    super.key,
    this.onSwipeRight,
    this.onSwipeLeft,
    this.behavior = HitTestBehavior.translucent,
    required this.child,
  });

  @override
  State<HorizontalSwipeDetector> createState() =>
      _HorizontalSwipeDetectorState();
}

class _HorizontalSwipeDetectorState extends State<HorizontalSwipeDetector> {
  double _accumulatedDx = 0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: widget.behavior,
      onHorizontalDragStart: (_) => _accumulatedDx = 0,
      onHorizontalDragUpdate: (details) {
        _accumulatedDx += details.delta.dx;
      },
      onHorizontalDragCancel: () => _accumulatedDx = 0,
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        final isSwipeRight =
            velocity > 250 || (_accumulatedDx > 72 && velocity >= 0);
        final isSwipeLeft =
            velocity < -250 || (_accumulatedDx < -72 && velocity <= 0);
        _accumulatedDx = 0;

        if (isSwipeRight) {
          widget.onSwipeRight?.call();
        } else if (isSwipeLeft) {
          widget.onSwipeLeft?.call();
        }
      },
      child: widget.child,
    );
  }
}

/// Detects a left-to-right horizontal swipe across unclaimed blank space.
class SwipeRightDetector extends StatelessWidget {
  final VoidCallback onSwipeRight;
  final HitTestBehavior behavior;
  final Widget child;

  const SwipeRightDetector({
    super.key,
    required this.onSwipeRight,
    this.behavior = HitTestBehavior.translucent,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return HorizontalSwipeDetector(
      behavior: behavior,
      onSwipeRight: onSwipeRight,
      child: child,
    );
  }
}
