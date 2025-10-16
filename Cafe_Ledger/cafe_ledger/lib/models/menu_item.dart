import 'package:pocketbase/pocketbase.dart';

class MenuItemModel {
  final String id;
  final String name;
  final double price;
  final String category;
  final bool active;
  final String? image; // ชื่อไฟล์รูป (ถ้ามี)

  MenuItemModel({
    required this.id,
    required this.name,
    required this.price,
    required this.category,
    required this.active,
    this.image,
  });

  // helper แปลงค่าทุกแบบให้เป็น bool
  static bool _toBool(dynamic v, {bool fallback = true}) {
    if (v is bool) return v;
    if (v is num) return v != 0;
    if (v is String) {
      final s = v.toLowerCase().trim();
      return s == 'true' || s == '1' || s == 'yes' || s == 'y';
    }
    return fallback;
  }

  factory MenuItemModel.fromRecord(RecordModel rec) {
    final d = rec.data;

    return MenuItemModel(
      id: rec.id,
      name: d['name'] ?? '',
      price: (d['price'] as num?)?.toDouble() ?? 0.0,
      category: d['category'] ?? '',
      active: _toBool(d['active'], fallback: true),
      image: d['image'] as String?, // ถ้าใช้ file field ของ PB จะเป็นชื่อไฟล์
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'category': category,
        'active': active,
        'image': image,
      };

  /// ✅ เพิ่ม getter สำหรับสร้าง URL ของรูป
  String? get imageUrl {
    if (image == null || image!.isEmpty) return null;

    // ถ้า field image เก็บ URL มาแล้ว
    if (image!.startsWith('http')) return image;

    // ถ้าเป็นแค่ชื่อไฟล์จาก PocketBase ต้องประกอบ URL
    // แก้ชื่อ collection ให้ตรงกับที่คุณตั้ง เช่น "menu_items"
    const collection = 'menu_items';
    const baseUrl = 'http://127.0.0.1:8090'; // เปลี่ยนเป็น domain ของคุณตอน deploy

    return '$baseUrl/api/files/$collection/$id/${Uri.encodeComponent(image!)}';
  }
}
