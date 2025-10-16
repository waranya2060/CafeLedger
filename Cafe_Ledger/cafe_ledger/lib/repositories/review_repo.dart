import '../services/pb_client.dart';
import '../models/review.dart';


class ReviewRepo {
final pb = PB.client;


Future<List<ReviewModel>> list() async {
final res = await pb.collection('reviews').getList(perPage: 100, page: 1, expand: 'menuItem');
return res.items.map((r) => ReviewModel.fromRecord(r)).toList();
}


Future<ReviewModel> create({
required String menuItemId,
required int rating,
required String comment,
required String reviewer,
}) async {
final rec = await pb.collection('reviews').create(body: {
'menuItem': menuItemId,
'rating': rating,
'comment': comment,
'reviewer': reviewer,
});
return ReviewModel.fromRecord(rec);
}


Future<void> remove(String id) async => pb.collection('reviews').delete(id);
}