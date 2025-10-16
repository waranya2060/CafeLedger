import '../services/pb_client.dart';
import '../models/stock_item.dart';


class StockRepo {
final pb = PB.client;


Future<List<StockItemModel>> list() async {
final res = await pb.collection('stock_items').getList(perPage: 100, page: 1, expand: 'product');
return res.items.map((r) => StockItemModel.fromRecord(r)).toList();
}


Future<StockItemModel> create(StockItemModel item) async {
final rec = await pb.collection('stock_items').create(body: item.toJson());
return StockItemModel.fromRecord(rec);
}


Future<StockItemModel> update(String id, Map<String, dynamic> patch) async {
final rec = await pb.collection('stock_items').update(id, body: patch);
return StockItemModel.fromRecord(rec);
}


Future<void> remove(String id) async => pb.collection('stock_items').delete(id);
}