// tool/seed.dart
import 'dart:math';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

Future<void> main(List<String> args) async {
  final baseUrl = 'http://127.0.0.1:8090';
  String email = '', password = '';

  // รับ --email --password
  for (var i = 0; i < args.length; i++) {
    if (args[i] == '--email' && i + 1 < args.length) email = args[i + 1];
    if (args[i] == '--password' && i + 1 < args.length) password = args[i + 1];
  }
  if (email.isEmpty || password.isEmpty) {
    print('Usage: dart run tool/seed.dart --email employee@example.com --password pass123');
    return;
  }

  final pb = PocketBase(baseUrl);

  // ----- LOGIN -----
  try {
    await pb.collection('employees').authWithPassword(email, password);
    print('✅ Login success as $email');
  } catch (e) {
    print('❌ Login failed: $e');
    return;
  }

  final rnd = Random();

  // ========= Helper: sources สำหรับรูปภาพ (หลายแหล่ง + lock) =========
  // แหล่ง 1: Picsum (เสถียร)
  String picsum(String seed) => 'https://picsum.photos/seed/$seed/1000/750';
  // แหล่ง 2: Unsplash Source (มี redirect แต่ใช้ได้)
  String unsplash(String query) => 'https://source.unsplash.com/featured/1000x750/?$query';

  // placeholder PNG 1x1 (สีเทาอ่อน) เผื่อทุกแหล่งล้มเหลว — รับรองอัปขึ้นได้แน่
  final placeholderPng = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQImWNgoD+gBwABXgD3oWc1SgAAAABJRU5ErkJggg==',
  );

  Future<Uint8List> fetchFromAny(List<String> urls,
      {int retriesPerUrl = 2, Duration timeout = const Duration(seconds: 8)}) async {
    final headers = {'User-Agent': 'CafeLedger-SeedScript/1.0'};
    for (final url in urls) {
      for (int t = 0; t < retriesPerUrl; t++) {
        try {
          final res = await http.get(Uri.parse(url), headers: headers).timeout(timeout);
          if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
            return res.bodyBytes;
          }
        } catch (_) {
          // retry รอบต่อไป
        }
      }
    }
    // ถ้าล้มเหลวทุกแหล่ง ให้ส่ง placeholder กลับไป
    return placeholderPng;
  }

  // ========= เมนูพร้อม “คีย์เวิร์ดภาพ” ให้แมตช์มากขึ้น =========
  // จะสุ่ม 5 เมนูจากรายการนี้
  final candidates = <Map<String, dynamic>>[
    {
      'name': 'เอสเปรสโซ่',
      'cat': 'coffee',
      'price': 55,
      'seeds': ['espresso', 'espresso-coffee'],
      'queries': ['espresso,coffee']
    },
    {
      'name': 'อเมริกาโน่',
      'cat': 'coffee',
      'price': 60,
      'seeds': ['americano', 'americano-coffee'],
      'queries': ['americano,coffee,black coffee']
    },
    {
      'name': 'คาปูชิโน่',
      'cat': 'coffee',
      'price': 65,
      'seeds': ['cappuccino', 'cappuccino-foam'],
      'queries': ['cappuccino,coffee,foam']
    },
    {
      'name': 'ลาเต้',
      'cat': 'coffee',
      'price': 65,
      'seeds': ['latte', 'latte-art'],
      'queries': ['latte,coffee,latte art']
    },
    {
      'name': 'มอคค่า',
      'cat': 'coffee',
      'price': 70,
      'seeds': ['mocha', 'mocha-coffee'],
      'queries': ['mocha,coffee,chocolate']
    },
    {
      'name': 'คาราเมลมัคคิอาโต้',
      'cat': 'coffee',
      'price': 75,
      'seeds': ['caramel-macchiato', 'macchiato-caramel'],
      'queries': ['caramel macchiato,coffee']
    },
    {
      'name': 'ชาไทยเย็น',
      'cat': 'tea',
      'price': 55,
      'seeds': ['thai-tea', 'thai-iced-tea'],
      'queries': ['thai tea,iced tea']
    },
    {
      'name': 'ชาเขียวเย็น',
      'cat': 'tea',
      'price': 60,
      'seeds': ['iced-green-tea', 'green-tea'],
      'queries': ['green tea,iced tea,matcha']
    },
    {
      'name': 'มัทฉะลาเต้',
      'cat': 'tea',
      'price': 75,
      'seeds': ['matcha-latte', 'matcha-latte-foam'],
      'queries': ['matcha latte,matcha']
    },
    {
      'name': 'โกโก้เย็น',
      'cat': 'other',
      'price': 60,
      'seeds': ['iced-cocoa', 'chocolate-drink'],
      'queries': ['iced cocoa,chocolate drink']
    },
    {
      'name': 'นมสดเย็น',
      'cat': 'other',
      'price': 55,
      'seeds': ['iced-milk', 'cold-milk'],
      'queries': ['iced milk,glass of milk']
    },
    {
      'name': 'ครัวซองต์เนย',
      'cat': 'bakery',
      'price': 45,
      'seeds': ['croissant', 'butter-croissant'],
      'queries': ['croissant, pastry']
    },
  ];

  // สุ่ม 5 รายการไม่ซ้ำ
  candidates.shuffle(rnd);
  final selected = candidates.take(5).toList();

  // ----- CREATE MENU ITEMS (มีรูป) + STOCK -----
  int createdMenus = 0;
  int createdStocks = 0;

  for (final m in selected) {
    try {
      // เตรียม URL หลายแหล่งตามคีย์เวิร์ด
      final seedList = (m['seeds'] as List).cast<String>();
      final queryList = (m['queries'] as List).cast<String>();

      final imageUrls = <String>[
        // Picsum (seed-based)
        for (final s in seedList) picsum(s),
        // Unsplash Source (keyword-based)
        for (final q in queryList) unsplash(q),
      ];

      // ดาวน์โหลดจากแหล่งที่มีให้สำเร็จสักอัน (มี retry + timeout)
      final bytes = await fetchFromAny(imageUrls);

      final file = http.MultipartFile.fromBytes(
        'image', // ต้องตรงกับชื่อฟิลด์ไฟล์ใน collection `menu_items`
        bytes,
        filename: '${m['cat']}-${m['name']}.jpg',
      );

      // 2) สร้าง menu_items + อัปโหลดรูป
      final menu = await pb.collection('menu_items').create(
        body: {
          'name': m['name'],
          'price': (m['price'] as num).toDouble(),
          'category': m['cat'],
          'active': true,
        },
        files: [file],
      );
      createdMenus++;

      // 3) สร้างสต็อกของเมนูนั้น
      final units = ['pcs', 'bag', 'box', 'bottle', 'cup'];
      final sku = 'SKU-${100000 + rnd.nextInt(900000)}';
      final qty = rnd.nextInt(40) + 10; // 10..49
      final unit = units[rnd.nextInt(units.length)];
      final low = rnd.nextInt(8) + 12; // 12..19 (>10)

      await pb.collection('stock_items').create(body: {
        'product': menu.id, // relation -> menu_items.id
        'sku': sku,
        'quantity': qty,
        'unit': unit,
        'lowThreshold': low,
      });
      createdStocks++;

      print('✅ ${m['name']}  (ราคา ${m['price']})  → SKU $sku, qty $qty $unit');
    } catch (e) {
      print('❌ สร้างเมนู "${m['name']}" ล้มเหลว: $e');
    }
  }

  print('🎉 เสร็จสิ้น: เมนูใหม่ $createdMenus รายการ (พร้อมรูป/หรือ placeholder) และสต็อก $createdStocks รายการ');
}
