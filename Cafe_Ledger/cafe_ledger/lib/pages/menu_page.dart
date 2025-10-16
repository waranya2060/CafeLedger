import 'dart:io' show File;
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../repositories/menu_repo.dart';
import '../models/menu_item.dart';

class MenuPage extends StatefulWidget {
  const MenuPage({super.key});
  @override
  State<MenuPage> createState() => _MenuPageState();
}

class _MenuPageState extends State<MenuPage> {
  final repo = MenuRepo();
  final _scrollController = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  String? _errorText;

  List<MenuItemModel> _all = [];
  List<MenuItemModel> _filtered = [];
  List<MenuItemModel> _displayItems = [];

  final _searchCtl = TextEditingController();
  String? _category;
  int _loadedCount = 20;
  final int _loadMoreIncrement = 20;

  @override
  void initState() {
    super.initState();
    _load();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchCtl.dispose();
    super.dispose();
  }

  // ===== Load & Filter =====
  void _onScroll() {
    if (_loadingMore || _loading) return;
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent * 0.8) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_displayItems.length >= _filtered.length) return;
    setState(() => _loadingMore = true);
    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() {
        _loadedCount += _loadMoreIncrement;
        _applyFilters();
        _loadingMore = false;
      });
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      final data = await repo.list();
      if (!mounted) return;
      _all = data;
      _loadedCount = 20;
      _applyFilters();
    } catch (e, st) {
      debugPrint('MenuPage _load error: $e\n$st');
      if (mounted) {
        setState(() => _errorText = 'โหลดเมนูไม่สำเร็จ: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(_errorText!), behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _applyFilters() {
    _filtered = _all.where((m) {
      final okCat = _category == null ? true : m.category == _category;
      final q = _searchCtl.text.trim().toLowerCase();
      final okSearch = q.isEmpty ? true : m.name.toLowerCase().contains(q);
      return okCat && okSearch;
    }).toList();

    _displayItems = _filtered.take(_loadedCount).toList();
    setState(() {});
  }

  // ===== Create / Edit Dialog =====
  Future<void> _openForm({MenuItemModel? edit}) async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController(text: edit?.name);
    final price = TextEditingController(text: edit?.price.toString());
    String category = edit?.category.isNotEmpty == true ? edit!.category : 'coffee';
    bool active = edit?.active ?? true;

    File? imageFile;
    Uint8List? webImageBytes;
    String? imagePath;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header (compact)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primaryContainer,
                        Theme.of(context).colorScheme.secondaryContainer,
                      ],
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        edit == null ? 'เพิ่มเมนูใหม่' : 'แก้ไขเมนู',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        edit == null ? 'กรอกข้อมูลเมนูที่ต้องการเพิ่ม' : 'แก้ไขข้อมูลเมนู ${edit!.name}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),

                // Form Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: name,
                            decoration: _inp(context, 'ชื่อเมนู', hint: 'เช่น คาปูชิโน่, ชาเขียว'),
                            maxLength: 100,
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อเมนู' : null,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: price,
                                  decoration: _inp(context, 'ราคา', suffix: '฿', hint: '0.00'),
                                  keyboardType: TextInputType.number,
                                  validator: (v) {
                                    final d = double.tryParse(v ?? '');
                                    if (d == null) return 'กรอกตัวเลข';
                                    if (d <= 0) return 'ราคา > 0';
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  value: category,
                                  decoration: _inp(context, 'หมวดหมู่'),
                                  items: const ['coffee', 'tea', 'bakery', 'other']
                                      .map((e) => DropdownMenuItem(
                                            value: e,
                                            child: Text(_getCategoryLabel(e)),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setDialogState(() => category = v ?? 'coffee'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Active
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: active ? Colors.green.shade50 : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active ? Colors.green.shade200 : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Text('สถานะการขาย', style: TextStyle(fontWeight: FontWeight.w700)),
                                const Spacer(),
                                Text(active ? 'พร้อมจำหน่าย' : 'ปิดการขาย'),
                                const SizedBox(width: 8),
                                Switch(
                                  value: active,
                                  onChanged: (v) => setDialogState(() => active = v),
                                  activeColor: Colors.green,
                                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Image Upload
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border.all(color: Theme.of(context).colorScheme.outline),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                const Text('รูปภาพเมนู', style: TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 8),
                                ElevatedButton(
                                  onPressed: () async {
                                    try {
                                      final picker = ImagePicker();
                                      final x = await picker.pickImage(
                                        source: ImageSource.gallery,
                                        maxWidth: 1024,
                                        maxHeight: 1024,
                                        imageQuality: 85,
                                      );
                                      if (x != null) {
                                        if (kIsWeb) {
                                          final bytes = await x.readAsBytes();
                                          setDialogState(() {
                                            webImageBytes = bytes;
                                            imageFile = null;
                                            imagePath = x.name;
                                          });
                                        } else {
                                          setDialogState(() {
                                            imageFile = File(x.path);
                                            webImageBytes = null;
                                            imagePath = x.path;
                                          });
                                        }
                                      }
                                    } catch (e) {
                                      debugPrint('Error picking image: $e');
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: Text('เลือกรูปภาพไม่สำเร็จ: $e'),
                                            behavior: SnackBarBehavior.floating,
                                            backgroundColor: Colors.red,
                                          ),
                                        );
                                      }
                                    }
                                  },
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  ),
                                  child: Text(imagePath == null ? 'เลือกรูปภาพ (ไม่บังคับ)' : 'เปลี่ยนรูปภาพ'),
                                ),

                                // Preview New Image
                                if (imagePath != null) ...[
                                  const SizedBox(height: 10),
                                  Stack(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          height: 180,
                                          width: double.infinity,
                                          color: Colors.grey.shade200,
                                          child: kIsWeb
                                              ? (webImageBytes != null
                                                  ? Image.memory(webImageBytes!, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (c, e, s) => _errorBox())
                                                  : _errorBox())
                                              : (imageFile != null
                                                  ? Image.file(imageFile!, fit: BoxFit.cover, gaplessPlayback: true, errorBuilder: (c, e, s) => _errorBox())
                                                  : _errorBox()),
                                        ),
                                      ),
                                      Positioned(
                                        top: 8,
                                        right: 8,
                                        child: Material(
                                          color: Colors.black54,
                                          borderRadius: BorderRadius.circular(16),
                                          child: InkWell(
                                            borderRadius: BorderRadius.circular(16),
                                            onTap: () {
                                              setDialogState(() {
                                                imageFile = null;
                                                webImageBytes = null;
                                                imagePath = null;
                                              });
                                            },
                                            child: const Padding(
                                              padding: EdgeInsets.all(6),
                                              child: Icon(Icons.close, color: Colors.white, size: 18),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],

                                // Preview Existing
                                if (imagePath == null &&
                                    edit?.imageUrl != null &&
                                    edit!.imageUrl!.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: Container(
                                      height: 180,
                                      width: double.infinity,
                                      color: Colors.grey.shade200,
                                      child: Image.network(
                                        edit.imageUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => _errorBox(),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Actions
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        ),
                        child: const Text('ยกเลิก'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;
                          try {
                            if (edit == null) {
                              await repo.create(
                                name: name.text.trim(),
                                price: double.parse(price.text.trim()),
                                category: category,
                                active: active,
                                imageFile: imageFile,
                                webImageBytes: webImageBytes,
                                webImageName: imagePath,
                              );
                            } else {
                              await repo.update(
                                edit.id,
                                {
                                  'name': name.text.trim(),
                                  'price': double.parse(price.text.trim()),
                                  'category': category,
                                  'active': active,
                                },
                                imageFile: imageFile,
                                webImageBytes: webImageBytes,
                                webImageName: imagePath,
                              );
                            }
                            if (!mounted) return;
                            Navigator.pop(context);
                            await _load();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Row(
                                  children: const [
                                    Icon(Icons.check_circle, color: Colors.white),
                                    SizedBox(width: 8),
                                    Text('บันทึกสำเร็จ'),
                                  ],
                                ),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: Colors.green.shade600,
                              ),
                            );
                          } catch (e, st) {
                            debugPrint('MenuPage save error: $e\n$st');
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('✗ บันทึกล้มเหลว: $e'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                        ),
                        child: const Text('บันทึก'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(MenuItemModel m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text('⚠️ ยืนยันการลบ', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'ต้องการลบเมนู "${m.name}" หรือไม่?\nการกระทำนี้ไม่สามารถย้อนกลับได้',
          style: const TextStyle(height: 1.4),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('ยกเลิก')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
            child: const Text('ลบเมนู'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await repo.remove(m.id);
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: const [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('ลบเมนูสำเร็จ'),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.green.shade600,
        ),
      );
    } catch (e, st) {
      debugPrint('MenuPage delete error: $e\n$st');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text('ลบเมนูล้มเหลว: $e')),
            ],
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade600,
        ),
      );
    }
  }

  // ===== Helpers =====
  static String _getCategoryLabel(String cat) {
    switch (cat) {
      case 'coffee': return 'กาแฟ';
      case 'tea': return 'ชา';
      case 'bakery': return 'เบเกอรี่';
      case 'other': return 'อื่นๆ';
      default: return cat;
    }
  }

  Color _getCategoryColor(String cat) {
    switch (cat) {
      case 'coffee': return Colors.brown.shade100;
      case 'tea': return Colors.green.shade100;
      case 'bakery': return Colors.orange.shade100;
      case 'other': return Colors.blue.shade100;
      default: return Colors.grey.shade100;
    }
  }

  Widget _errorBox() => Container(
        height: 150,
        color: Colors.grey.shade300,
        child: const Center(child: Text('⚠️', style: TextStyle(fontSize: 48))),
      );

  InputDecoration _inp(BuildContext context, String label, {String? suffix, String? hint}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      suffixText: suffix,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      filled: true,
      fillColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.3),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  // ==== MAIN PAGE (Header + Grid) ====
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Theme.of(context).colorScheme.primaryContainer,
                        Theme.of(context).colorScheme.secondaryContainer,
                      ],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(
                            'จัดการเมนู',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const Spacer(),
                          FilledButton(
                            onPressed: () => _openForm(),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              minimumSize: const Size(36, 36),
                            ),
                            child: const Text('+ เพิ่มเมนู'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SizedBox(
                            width: 300,
                            child: TextField(
                              controller: _searchCtl,
                              decoration: InputDecoration(
                                hintText: 'ค้นหาชื่อเมนู...',
                                prefixIcon: const Icon(Icons.search, size: 18),
                                suffixIcon: _searchCtl.text.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () {
                                          _searchCtl.clear();
                                          _loadedCount = 20;
                                          _applyFilters();
                                        },
                                        icon: const Icon(Icons.close, size: 16),
                                      ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide.none,
                                ),
                                filled: true,
                                fillColor: Colors.white,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              ),
                              style: const TextStyle(fontSize: 13),
                              onChanged: (_) {
                                _loadedCount = 20;
                                _applyFilters();
                              },
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
                            child: DropdownButton<String?>(
                              value: _category,
                              hint: const Text('ทุกหมวดหมู่', style: TextStyle(fontSize: 13)),
                              underline: const SizedBox(),
                              borderRadius: BorderRadius.circular(10),
                              items: const [
                                DropdownMenuItem<String?>(value: null, child: Text('ทุกหมวดหมู่')),
                                DropdownMenuItem(value: 'coffee', child: Text('กาแฟ')),
                                DropdownMenuItem(value: 'tea', child: Text('ชา')),
                                DropdownMenuItem(value: 'bakery', child: Text('เบเกอรี่')),
                                DropdownMenuItem(value: 'other', child: Text('อื่นๆ')),
                              ],
                              onChanged: (v) {
                                _category = v;
                                _loadedCount = 20;
                                _applyFilters();
                              },
                            ),
                          ),
                          IconButton(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh, size: 18),
                            tooltip: 'รีเฟรช',
                            style: IconButton.styleFrom(
                              backgroundColor: Colors.white,
                              padding: const EdgeInsets.all(8),
                              minimumSize: const Size(36, 36),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (!_loading && _errorText == null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    alignment: Alignment.centerLeft,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'แสดง ${_displayItems.length} / ${_filtered.length} รายการ',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),

                // Content: Grid
                Expanded(
                  child: _loading
                      ? const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CircularProgressIndicator(),
                              SizedBox(height: 10),
                              Text('กำลังโหลดข้อมูล...', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : _errorText != null
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.error_outline, size: 56, color: Colors.red),
                                    const SizedBox(height: 8),
                                    Text(_errorText!, textAlign: TextAlign.center),
                                    const SizedBox(height: 8),
                                    FilledButton(onPressed: _load, child: const Text('ลองใหม่')),
                                  ],
                                ),
                              ),
                            )
                          : _buildMenuList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Grid List =====
  Widget _buildMenuList() {
    if (_displayItems.isEmpty) {
      return const Center(child: Text('📭 ไม่พบรายการเมนู'));
    }

    final width = MediaQuery.of(context).size.width;
    final cross = _calcColumns(width);

    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 3 / 4.25, // สูงขึ้นเล็กน้อย ลดโอกาส overflow
      ),
      itemCount: _displayItems.length + (_displayItems.length < _filtered.length ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == _displayItems.length) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _loadingMore ? const CircularProgressIndicator() : const SizedBox.shrink(),
            ),
          );
        }

        final m = _displayItems[index];
        final catColor = _getCategoryColor(m.category);

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _openForm(edit: m),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade200),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.06),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image + ribbons
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(14),
                            topRight: Radius.circular(14),
                          ),
                          child: _menuImage(context, m),
                        ),
                      ),
                      if (_isPromotion(m))
                        Positioned(
                          top: 8,
                          left: 8,
                          child: _ribbon(label: 'Promotion', bg: const Color(0xFFFFEEF0), fg: const Color(0xFFBE123C)),
                        ),
                      if (_isLowStock(m))
                        Positioned(
                          top: 8,
                          right: 8,
                          child: _ribbon(label: 'Low stock', bg: const Color(0xFFFFF7ED), fg: const Color(0xFFB45309)),
                        ),
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: _priceTag(context, m.price), // ใช้ป้ายราคาใหม่
                      ),
                    ],
                  ),
                ),

                // Title + chips + actions
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        m.name,
                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      // ใช้ Wrap แทน Row เพื่อลด overflow
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _chip(text: _getCategoryLabel(m.category), bg: catColor, fg: Colors.black87),
                          _chip(
                            text: m.active ? 'พร้อมขาย' : 'ปิดขาย',
                            bg: m.active ? Colors.green.shade50 : Colors.grey.shade200,
                            bd: m.active ? Colors.green.shade300 : Colors.grey.shade400,
                            fg: m.active ? Colors.green.shade700 : Colors.grey.shade700,
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => _openForm(edit: m),
                                icon: const Icon(Icons.edit_outlined, size: 18),
                                tooltip: 'แก้ไข',
                                style: IconButton.styleFrom(
                                  backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                  foregroundColor: Theme.of(context).colorScheme.primary,
                                  padding: const EdgeInsets.all(6),
                                  minimumSize: const Size(32, 32),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: () => _confirmDelete(m),
                                icon: const Icon(Icons.delete_outline, size: 18),
                                tooltip: 'ลบ',
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.red.shade50,
                                  foregroundColor: Colors.red.shade700,
                                  padding: const EdgeInsets.all(6),
                                  minimumSize: const Size(32, 32),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ===== Grid helpers =====
  int _calcColumns(double width) {
    if (width >= 1400) return 6;
    if (width >= 1200) return 5;
    if (width >= 992)  return 4;
    if (width >= 768)  return 3;
    return 2;
  }

  Widget _menuImage(BuildContext context, MenuItemModel m) {
    final url = m.imageUrl ?? '';
    if (url.isEmpty) return _imageFallback(context, m);
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, __, ___) => _imageFallback(context, m),
      loadingBuilder: (c, child, progress) {
        if (progress == null) return child;
        return Container(
          color: Colors.grey.shade200,
          child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
        );
      },
    );
  }

  /// ป้ายราคาแบบโทนโปร ดูไม่เหลือง-ดำจนเกินไป
  Widget _priceTag(BuildContext context, double price) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFFFE8A3), // เหลืองนุ่ม
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 4, offset: Offset(0, 1))],
      ),
      child: Text(
        '฿${price.toStringAsFixed(2)}',
        style: TextStyle(
          fontWeight: FontWeight.w800,
          fontSize: 12,
          color: isDark ? Colors.black : const Color(0xFF5B3B00), // น้ำตาลเข้มใน Light mode
        ),
      ),
    );
  }

  /// ใช้เมื่อโหลดรูปไม่ได้/ไม่มีรูป
  Widget _imageFallback(BuildContext context, MenuItemModel m) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).colorScheme.primaryContainer,
            Theme.of(context).colorScheme.secondaryContainer,
          ],
        ),
      ),
      child: Center(
        child: Text(
          (m.name.isNotEmpty ? m.name[0] : '?').toUpperCase(),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onPrimaryContainer,
          ),
        ),
      ),
    );
  }

  Widget _ribbon({required String label, required Color bg, required Color fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: fg.withOpacity(0.2)),
        boxShadow: const [BoxShadow(color: Color(0x1A000000), blurRadius: 6, offset: Offset(0, 2))],
      ),
      child: Text(label, style: TextStyle(color: fg, fontWeight: FontWeight.w800, fontSize: 12)),
    );
  }

  Widget _chip({required String text, Color? bg, Color? bd, Color? fg}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg ?? Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
        border: bd == null ? null : Border.all(color: bd),
      ),
      child: Text(text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg ?? Colors.black87)),
    );
  }

  bool _isPromotion(MenuItemModel m) {
    // TODO: Hook กับข้อมูลจริง
    return false;
  }

  bool _isLowStock(MenuItemModel m) {
    // TODO: Hook กับข้อมูลจริง
    return false;
  }
}
