import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final orderActionsProvider = Provider<OrderActions>((ref) {
  return OrderActions();
});

class OrderActions {
  Future<void> createInvoice(int orderId) async {
    // Placeholder: simulate an async call to create an invoice.
    debugPrint('Creating invoice for order: $orderId');
    await Future.delayed(const Duration(milliseconds: 200));
  }
}
