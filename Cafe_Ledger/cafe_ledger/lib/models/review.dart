import 'package:pocketbase/pocketbase.dart';

class ReviewModel {
  final String id;
  final String menuItemId;    // relation -> menu_items
  final int rating;           // 1..5
  final String comment;
  final String reviewer;      // ชื่อลูกค้า
  final String? menuName;     // from expand

  ReviewModel({
    required this.id,
    required this.menuItemId,
    required this.rating,
    required this.comment,
    required this.reviewer,
    this.menuName,
  });

  factory ReviewModel.fromRecord(RecordModel rec) {
    final d = rec.data;

    String? mName;
    final dynamic exp = rec.expand?['menuItem'];
    if (exp is RecordModel) {
      mName = exp.data['name'];
    } else if (exp is List && exp.isNotEmpty && exp.first is RecordModel) {
      mName = (exp.first as RecordModel).data['name'];
    }

    return ReviewModel(
      id: rec.id,
      menuItemId: d['menuItem'],
      rating: (d['rating'] as num?)?.toInt() ?? 0,
      comment: d['comment'] ?? '',
      reviewer: d['reviewer'] ?? '',
      menuName: mName,
    );
  }

  Map<String, dynamic> toJson() => {
        'menuItem': menuItemId,
        'rating': rating,
        'comment': comment,
        'reviewer': reviewer,
      };
}
