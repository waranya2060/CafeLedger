import 'dart:io' show File;
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';

import '../services/pb_client.dart';
import '../models/menu_item.dart';

class MenuRepo {
  final pb = PB.client;

  Future<List<MenuItemModel>> list() async {
    final res = await pb.collection('menu_items').getList(perPage: 100, page: 1);
    return res.items.map((r) => MenuItemModel.fromRecord(r)).toList();
  }

  Future<MenuItemModel> create({
    required String name,
    required double price,
    required String category,
    bool active = true,
    File? imageFile,
    Uint8List? webImageBytes,
    String? webImageName,
  }) async {
    final body = {
      'name': name,
      'price': price,
      'category': category,
      'active': active,
    };

    final files = <http.MultipartFile>[];

    if (imageFile != null) {
      files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: imageFile.uri.pathSegments.last,
      ));
    } else if (webImageBytes != null) {
      files.add(http.MultipartFile.fromBytes(
        'image',
        webImageBytes,
        filename: webImageName ?? 'upload.jpg',
      ));
    }

    final rec = await pb.collection('menu_items').create(
      body: body,
      files: files, // ✅ ส่ง [] ถ้าไม่มีไฟล์
    );
    return MenuItemModel.fromRecord(rec);
  }

  Future<MenuItemModel> update(
    String id,
    Map<String, dynamic> patch, {
    File? imageFile,
    Uint8List? webImageBytes,
    String? webImageName,
  }) async {
    final files = <http.MultipartFile>[];

    if (imageFile != null) {
      files.add(await http.MultipartFile.fromPath(
        'image',
        imageFile.path,
        filename: imageFile.uri.pathSegments.last,
      ));
    } else if (webImageBytes != null) {
      files.add(http.MultipartFile.fromBytes(
        'image',
        webImageBytes,
        filename: webImageName ?? 'upload.jpg',
      ));
    }

    final rec = await pb.collection('menu_items').update(
      id,
      body: patch,
      files: files, // ✅ ส่ง [] ถ้าไม่มีไฟล์
    );
    return MenuItemModel.fromRecord(rec);
  }

  Future<void> remove(String id) async {
    await pb.collection('menu_items').delete(id);
  }
}
