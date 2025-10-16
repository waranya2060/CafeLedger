import 'package:pocketbase/pocketbase.dart';
import 'pb_client.dart';

class AuthService {
  final PocketBase pb = PB.client;

  Future<RecordAuth> loginEmployee(String email, String password) async {
    final auth = await pb.collection('employees').authWithPassword(email, password);
    return auth; // token จะถูกเก็บใน pb.authStore ให้อัตโนมัติ
  }

  /// ทำให้รองรับ `await` ในที่เรียกใช้
  Future<void> logout() async {
    pb.authStore.clear();
    // ถ้ามีการ call API อื่น ๆ ตอน logout ในอนาคต ก็ใส่ await เพิ่มได้
  }

  bool get isLoggedIn => pb.authStore.isValid;
  String? get userId => pb.authStore.model?.id;
}
