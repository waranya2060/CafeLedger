import 'package:pocketbase/pocketbase.dart';

class OrderItemModel {
  final String id;
  final String orderId;
  final String menuItemId;
  final int qty;
  final double price;
  final double subtotal;
  final String? menuName; // from expand

  OrderItemModel({
    required this.id,
    required this.orderId,
    required this.menuItemId,
    required this.qty,
    required this.price,
    required this.subtotal,
    this.menuName,
  });

  factory OrderItemModel.fromRecord(RecordModel rec) {
    final d = rec.data;

    String? menuName;
    final dynamic exp = rec.expand?['menuItem'];
    if (exp is RecordModel) {
      menuName = exp.data['name'];
    } else if (exp is List && exp.isNotEmpty && exp.first is RecordModel) {
      menuName = (exp.first as RecordModel).data['name'];
    }

    return OrderItemModel(
      id: rec.id,
      orderId: d['order'],
      menuItemId: d['menuItem'],
      qty: (d['qty'] as num).toInt(),
      price: (d['price'] as num).toDouble(),
      subtotal: (d['subtotal'] as num).toDouble(),
      menuName: menuName,
    );
  }

  Map<String, dynamic> toJson() => {
        'order': orderId,
        'menuItem': menuItemId,
        'qty': qty,
        'price': price,
        'subtotal': subtotal,
      };
}
