import 'package:pocketbase/pocketbase.dart';


class OrderModel {
final String id;
final String createdBy; // relation -> employees
final String status; // pending/paid/cancelled
final String? paymentMethod; // cash/qr/card
final double total;


OrderModel({
required this.id,
required this.createdBy,
required this.status,
required this.total,
this.paymentMethod,
});


factory OrderModel.fromRecord(RecordModel rec) {
final d = rec.data;
return OrderModel(
id: rec.id,
createdBy: d['createdBy'],
status: d['status'] ?? 'pending',
paymentMethod: d['paymentMethod'],
total: (d['total'] as num?)?.toDouble() ?? 0,
);
}


Map<String, dynamic> toJson() => {
'createdBy': createdBy,
'status': status,
'paymentMethod': paymentMethod,
'total': total,
};
}