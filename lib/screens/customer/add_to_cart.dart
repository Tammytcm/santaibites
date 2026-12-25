import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../models/line_note.dart';
import '../../models/menu_item.dart';
import '../../state/cart_controller.dart';
import '../../utils/order_calculator.dart';
import '../../widgets/states.dart';

/// Adds an item and explains any limit. Returns false if nothing was added.
bool addToCart(BuildContext context, MenuItem item, int qty, {LineNote note = LineNote.none}) {
  switch (context.read<CartController>().add(item, qty, note: note)) {
    case AddResult.added:
      return true;
    case AddResult.limitReached:
      showMessage(context, 'You can order at most ${item.maxOrderQty} × ${item.name}.');
      return true;
    case AddResult.nothingAdded:
      showMessage(context, 'You can order at most ${item.maxOrderQty} × ${item.name}.', error: true);
    case AddResult.tooManyLines:
      showMessage(context, 'Your cart can have at most ${OrderLimits.maxLines} different lines.', error: true);
    case AddResult.unavailable:
      showMessage(context, '${item.name} is sold out.', error: true);
  }
  return false;
}
