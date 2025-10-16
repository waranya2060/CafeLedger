import 'package:pocketbase/pocketbase.dart';

class StockItemModel {
  final String id;
  final String productId;          // relation -> menu_items
  final String sku;
  final int quantity;
  final String unit;               // pcs, bag, box, bottle, cup
  final int lowThreshold;
  final String? productName;       // from expand

  StockItemModel({
    required this.id,
    required this.productId,
    required this.sku,
    required this.quantity,
    required this.unit,
    required this.lowThreshold,
    this.productName,
  });

  factory StockItemModel.fromRecord(RecordModel rec) {
    final d = rec.data;

    String? pName;
    final dynamic exp = rec.expand?['product'];
    if (exp is RecordModel) {
      pName = exp.data['name'];
    } else if (exp is List && exp.isNotEmpty && exp.first is RecordModel) {
      pName = (exp.first as RecordModel).data['name'];
    }

    return StockItemModel(
      id: rec.id,
      productId: d['product'],
      sku: d['sku'] ?? '',
      quantity: (d['quantity'] as num?)?.toInt() ?? 0,
      unit: d['unit'] ?? 'pcs',
      lowThreshold: (d['lowThreshold'] as num?)?.toInt() ?? 10,
      productName: pName,
    );
  }

  Map<String, dynamic> toJson() => {
        'product': productId,
        'sku': sku,
        'quantity': quantity,
        'unit': unit,
        'lowThreshold': lowThreshold,
      };
}
