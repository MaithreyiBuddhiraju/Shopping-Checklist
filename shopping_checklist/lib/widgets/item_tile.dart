import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/category.dart';
import '../models/item.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'sheets.dart';

/// One checklist row: checkbox · name · qty stepper · drag handle.
/// Tap toggles checked, long-press edits, swipe left deletes (with undo).
class ItemTile extends StatelessWidget {
  final Item item;
  final Category category;
  final int index;

  const ItemTile({
    super.key,
    required this.item,
    required this.category,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();

    // The drag handle sits outside Dismissible's hit-test region: nesting it
    // inside meant a real finger's diagonal jitter at drag-start put the
    // handle's ImmediateMultiDragGestureRecognizer and Dismissible's
    // HorizontalDragGestureRecognizer in the same gesture arena, which read
    // as "glitchy" reordering (a flash of the delete background, stutter).
    return Container(
      decoration: BoxDecoration(
        color: item.checked ? const Color(0xFFF7FBF8) : null,
        border: const Border(bottom: BorderSide(color: Color(0xFFFAF3EC))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Dismissible(
              key: ValueKey('dismiss-item-${item.id}'),
              direction: DismissDirection.endToStart,
              background: Container(
                color: Colors.red.shade400,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                child: const Icon(Icons.delete_outline, color: Colors.white),
              ),
              onDismissed: (_) {
                final messenger = ScaffoldMessenger.of(context);
                app.deleteItem(item);
                messenger.showSnackBar(SnackBar(
                  content: Text('Deleted "${item.name}"'),
                  action: SnackBarAction(
                    label: 'Undo',
                    onPressed: () => app.restoreItem(item),
                  ),
                  // SnackBar.persist defaults to true whenever an action is
                  // set, which disables the auto-dismiss timeout — without
                  // this the toast never goes away on its own.
                  persist: false,
                ));
              },
              child: InkWell(
                onTap: () => app.toggleChecked(item),
                onLongPress: () => showItemSheet(context, category, item: item),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      Checkbox(
                        value: item.checked,
                        onChanged: (_) => app.toggleChecked(item),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.name,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color:
                                    item.checked ? AppColors.struckText : null,
                                decoration: item.checked
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: AppColors.struckText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _QtyStepper(item: item),
                    ],
                  ),
                ),
              ),
            ),
          ),
          ReorderableDragStartListener(
            index: index,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              child: Icon(Icons.drag_indicator,
                  size: 20, color: AppColors.struckText),
            ),
          ),
        ],
      ),
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final Item item;
  const _QtyStepper({required this.item});

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepButton(
          icon: Icons.remove,
          enabled: item.quantity > 1,
          onTap: () => app.setQuantity(item, item.quantity - 1),
        ),
        InkWell(
          onTap: () => showQuantityDialog(context, item),
          borderRadius: BorderRadius.circular(6),
          child: Container(
            constraints: const BoxConstraints(minWidth: 28),
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
            alignment: Alignment.center,
            child: Text(
              '${item.quantity}',
              style:
                  const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
        _stepButton(
          icon: Icons.add,
          enabled: true,
          onTap: () => app.setQuantity(item, item.quantity + 1),
        ),
      ],
    );
  }

  Widget _stepButton({
    required IconData icon,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return InkWell(
      // Even when disabled, keep a no-op onTap (not null) so this InkWell
      // still claims the gesture — otherwise a null onTap drops out of the
      // gesture arena and the tap falls through to the row's outer InkWell,
      // which toggles the item as checked.
      onTap: enabled ? onTap : () {},
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(
          icon,
          size: 18,
          color: enabled ? AppColors.navy : AppColors.struckText,
        ),
      ),
    );
  }
}
