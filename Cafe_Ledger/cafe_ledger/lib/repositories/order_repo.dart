import '../services/pb_client.dart';
import '../models/order.dart';
import '../models/order_item.dart';

class OrderRepo {
  final pb = PB.client;

  Future<List<OrderModel>> list() async {
    final res = await pb.collection('orders').getList(perPage: 100, page: 1);
    return res.items.map((r) => OrderModel.fromRecord(r)).toList();
  }

  Future<OrderModel> createOrder(String employeeId) async {
    final rec = await pb.collection('orders').create(body: {
      'createdBy': employeeId,
      'status': 'pending',
      'total': 0,
    });
    return OrderModel.fromRecord(rec);
  }

  Future<OrderItemModel> addOrderItem({
    required String orderId,
    required String menuItemId,
    required int qty,
    required double price,
  }) async {
    final subtotal = double.parse((qty * price).toStringAsFixed(2));
    final rec = await pb.collection('order_items').create(body: {
      'order': orderId,
      'menuItem': menuItemId,
      'qty': qty,
      'price': price,
      'subtotal': subtotal,
    });
    return OrderItemModel.fromRecord(rec);
  }

  Future<List<OrderItemModel>> itemsOf(String orderId) async {
    final res = await pb.collection('order_items').getList(
      perPage: 200,
      page: 1,
      filter: 'order = "$orderId"',
      expand: 'menuItem',
    );
    return res.items.map((r) => OrderItemModel.fromRecord(r)).toList();
  }

  Future<OrderModel> finalize({
    required String orderId,
    required String status, // paid/cancelled
    String? paymentMethod,
  }) async {
    final items = await itemsOf(orderId);
    final total = items.fold<double>(0.0, (p, e) => p + e.subtotal);
    final rec = await pb.collection('orders').update(orderId, body: {
      'total': double.parse(total.toStringAsFixed(2)),
      'status': status,
      'paymentMethod': paymentMethod,
    });
    return OrderModel.fromRecord(rec);
  }

  Future<void> removeOrder(String id) async {
    final items = await itemsOf(id);
    for (final it in items) {
      await pb.collection('order_items').delete(it.id);
    }
    await pb.collection('orders').delete(id);
  }
}
