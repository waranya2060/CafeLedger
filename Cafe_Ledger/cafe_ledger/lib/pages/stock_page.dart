import 'package:flutter/material.dart';
import '../repositories/stock_repo.dart';
import '../repositories/menu_repo.dart';
import '../models/stock_item.dart';
import '../models/menu_item.dart';

class StockPage extends StatefulWidget {
  const StockPage({super.key});
  @override
  State<StockPage> createState() => _StockPageState();
}

class _StockPageState extends State<StockPage> {
  final stockRepo = StockRepo();
  final menuRepo = MenuRepo();

  bool _loading = true;
  String? _errorText;

  List<StockItemModel> stocks = [];

  /// map เก็บชื่อเมนูจาก MenuRepo เพื่อ resolve productId -> name
  Map<String, String> _menuNameById = {};

  // Filter
  final _searchCtl = TextEditingController();
  bool _showLowStockOnly = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      // โหลดสต็อก + เมนู เพื่อทำชื่อจาก id
      final s = await stockRepo.list();
      final menus = await menuRepo.list();
      final nameMap = <String, String>{for (final m in menus) m.id: m.name};

      if (!mounted) return;
      setState(() {
        stocks = s;
        _menuNameById = nameMap;
      });
    } catch (e, st) {
      debugPrint('StockPage _load error: $e\n$st');
      if (mounted) {
        setState(() => _errorText = 'โหลดสต็อกไม่สำเร็จ: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_errorText!),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// คืนชื่อเมนูจาก map ถ้าไม่มีให้ fallback เป็น productName -> productId
  String _nameOf(StockItemModel s) =>
      _menuNameById[s.productId] ?? s.productName ?? s.productId;

  List<StockItemModel> get _filteredStocks {
    var result = stocks;

    final q = _searchCtl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((s) {
        final name = _nameOf(s).toLowerCase();
        final sku = s.sku.toLowerCase();
        return name.contains(q) || sku.contains(q);
      }).toList();
    }

    if (_showLowStockOnly) {
      result = result.where((s) => s.quantity <= s.lowThreshold).toList();
    }

    return result;
  }

  Future<void> _createOrEdit({StockItemModel? edit}) async {
    final formKey = GlobalKey<FormState>();

    // ต้องกรอกชื่อเมนูใหม่เมื่อ "เพิ่ม"
    final newMenuNameCtl = TextEditingController();

    // ฟิลด์สต็อก
    final sku = TextEditingController(text: edit?.sku);
    final qty = TextEditingController(text: (edit?.quantity ?? 0).toString());
    String unit = edit?.unit ?? 'pcs';
    final low = TextEditingController(text: (edit?.lowThreshold ?? 11).toString());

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
                // Header
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade700,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(16),
                      topRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          edit == null ? Icons.add_box : Icons.edit,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              edit == null ? 'เพิ่มสต็อก' : 'แก้ไขสต็อก',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              edit == null ? 'สร้างเมนูและเพิ่มสต็อกใหม่' : _nameOf(edit),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white),
                        visualDensity: VisualDensity.compact,
                      )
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
                          if (edit == null) ...[
                            TextFormField(
                              controller: newMenuNameCtl,
                              decoration: _inp('ชื่อเมนูใหม่', icon: Icons.label_outline),
                              validator: (v) =>
                                  (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อเมนู' : null,
                            ),
                            const SizedBox(height: 12),
                          ] else ...[
                            InputDecorator(
                              decoration: _inp('สินค้า (เมนู)', icon: Icons.inventory_2_outlined),
                              child: Text(
                                _nameOf(edit),
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],

                          // SKU
                          TextFormField(
                            controller: sku,
                            decoration: _inp('SKU / รหัสสินค้า', icon: Icons.qr_code_2),
                            validator: (v) =>
                                (v == null || v.trim().isEmpty) ? 'กรุณากรอก SKU' : null,
                          ),
                          const SizedBox(height: 12),

                          // Quantity & Unit Row
                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: TextFormField(
                                  controller: qty,
                                  decoration: _inp('จำนวน', icon: Icons.inventory),
                                  keyboardType: TextInputType.number,
                                  validator: (v) {
                                    final num = int.tryParse(v ?? '');
                                    if (num == null) return 'กรอกตัวเลข';
                                    if (num < 0) return 'ต้อง ≥ 0';
                                    return null;
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 3,
                                child: DropdownButtonFormField<String>(
                                  value: unit,
                                  decoration: _inp('หน่วย', icon: Icons.straighten),
                                  items: const ['pcs', 'bag', 'box', 'bottle', 'cup']
                                      .map((e) => DropdownMenuItem(
                                            value: e,
                                            child: Text(_getUnitLabel(e)),
                                          ))
                                      .toList(),
                                  onChanged: (v) => setDialogState(() => unit = v ?? 'pcs'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Low Threshold
                          TextFormField(
                            controller: low,
                            decoration: _inp(
                              'จุดเตือนสต็อกต่ำ',
                              icon: Icons.warning_amber_rounded,
                              helper: 'ระบบจะแจ้งเตือนเมื่อสต็อกต่ำกว่าค่านี้ (ต้อง > 10)',
                              filledColor: Colors.orange.shade50,
                            ),
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final num = int.tryParse(v ?? '');
                              if (num == null) return 'กรอกตัวเลข';
                              if (num <= 10) return 'ต้องมากกว่า 10';
                              return null;
                            },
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
                    color: Colors.grey.shade50,
                    borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(16),
                      bottomRight: Radius.circular(16),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                          visualDensity: VisualDensity.compact,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text('ยกเลิก'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: () async {
                          if (!formKey.currentState!.validate()) return;

                          try {
                            final lowVal = int.parse(low.text.trim());
                            final qtyVal = int.parse(qty.text.trim());

                            if (edit == null) {
                              // 1) สร้างเมนูใหม่
                              final newMenu = await menuRepo.create(
                                name: newMenuNameCtl.text.trim(),
                                price: 0,
                                category: 'other',
                                active: true,
                                imageFile: null,
                              );

                              // put ลงแผนที่ชื่อ เพื่อโชว์ทันทีหลังบันทึก
                              _menuNameById[newMenu.id] = newMenu.name;

                              // 2) สร้างสต็อกให้เมนูใหม่
                              await stockRepo.create(StockItemModel(
                                id: '-',
                                productId: newMenu.id,
                                sku: sku.text.trim(),
                                quantity: qtyVal,
                                unit: unit,
                                lowThreshold: lowVal,
                              ));
                            } else {
                              // อัปเดตเฉพาะสต็อก
                              await stockRepo.update(edit.id, {
                                'product': edit.productId,
                                'sku': sku.text.trim(),
                                'quantity': qtyVal,
                                'unit': unit,
                                'lowThreshold': lowVal,
                              });
                            }

                            if (context.mounted) Navigator.pop(context);
                            await _load();
                            if (!mounted) return;
                            _okSnack('บันทึกสำเร็จ');
                          } catch (e, st) {
                            debugPrint('StockPage save error: $e\n$st');
                            if (!mounted) return;
                            _errSnack('บันทึกล้มเหลว: $e');
                          }
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          backgroundColor: Colors.blue.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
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

  void _okSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Text(msg),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.green.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _errSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(msg)),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.red.shade600,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _confirmDelete(StockItemModel s) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        icon: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: Colors.red.shade50,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.delete_forever, color: Colors.red.shade700, size: 24),
        ),
        title: const Text('ยืนยันการลบ', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(
          'ต้องการลบสต็อก "${_nameOf(s)}" หรือไม่?\nการกระทำนี้ไม่สามารถย้อนกลับได้',
          style: const TextStyle(height: 1.4),
          textAlign: TextAlign.center,
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(context, false),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('ยกเลิก'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('ลบสต็อก'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    try {
      await stockRepo.remove(s.id);
      await _load();
      if (!mounted) return;
      _okSnack('ลบสต็อกสำเร็จ');
    } catch (e, st) {
      debugPrint('StockPage delete error: $e\n$st');
      if (!mounted) return;
      _errSnack('ลบสต็อกล้มเหลว: $e');
    }
  }

  static String _getUnitLabel(String unit) {
    switch (unit) {
      case 'pcs':
        return 'ชิ้น';
      case 'bag':
        return 'ถุง';
      case 'box':
        return 'กล่อง';
      case 'bottle':
        return 'ขวด';
      case 'cup':
        return 'ถ้วย';
      default:
        return unit;
    }
  }

  Color _getStockStatusBg(StockItemModel s) {
    if (s.quantity <= s.lowThreshold) return Colors.red.shade50;
    if (s.quantity <= s.lowThreshold * 1.5) return Colors.orange.shade50;
    return Colors.green.shade50;
  }

  Color _getStockStatusBorder(StockItemModel s) {
    if (s.quantity <= s.lowThreshold) return Colors.red.shade200;
    if (s.quantity <= s.lowThreshold * 1.5) return Colors.orange.shade200;
    return Colors.green.shade200;
  }

  Color _getStockStatusFg(StockItemModel s) {
    if (s.quantity <= s.lowThreshold) return Colors.red.shade700;
    if (s.quantity <= s.lowThreshold * 1.5) return Colors.orange.shade700;
    return Colors.green.shade700;
  }

  // ===== Page =====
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
                _header(),

                // Stats
                if (!_loading && _errorText == null) _statsRow(),

                // Content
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
                          ? _errorBox(_errorText!)
                          : _buildStockGrid(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Header =====
  Widget _header() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.inventory_2_outlined, color: Colors.blue.shade700, size: 20),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'จัดการสต็อก',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1A1A1A),
                      letterSpacing: -0.2,
                    ),
                  ),
                  Text(
                    'ติดตามและจัดการสินค้าคงคลัง',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _createOrEdit(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('เพิ่มสต็อก'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.blue.shade700,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Search & Filter
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtl,
                  decoration: InputDecoration(
                    hintText: 'ค้นหา SKU หรือชื่อสินค้า...',
                    hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                    prefixIcon: Icon(Icons.search, color: Colors.grey.shade500, size: 18),
                    suffixIcon: _searchCtl.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              _searchCtl.clear();
                              setState(() {});
                            },
                            icon: const Icon(Icons.close, size: 16),
                            color: Colors.grey.shade600,
                            visualDensity: VisualDensity.compact,
                          ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: Colors.blue.shade700, width: 1.5),
                    ),
                    filled: true,
                    fillColor: Colors.grey.shade50,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                tooltip: 'รีเฟรช',
                color: Colors.grey.shade700,
                style: IconButton.styleFrom(
                  padding: const EdgeInsets.all(10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: Colors.grey.shade300),
                  ),
                  backgroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: _showLowStockOnly ? Colors.orange.shade50 : Colors.white,
                  border: Border.all(
                    color: _showLowStockOnly ? Colors.orange.shade300 : Colors.grey.shade300,
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Checkbox(
                      value: _showLowStockOnly,
                      onChanged: (v) => setState(() => _showLowStockOnly = v ?? false),
                      activeColor: Colors.orange.shade700,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: _showLowStockOnly ? Colors.orange.shade700 : Colors.grey.shade600,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'สต็อกต่ำ',
                      style: TextStyle(
                        color: _showLowStockOnly ? Colors.orange.shade900 : Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ===== Stats =====
  Widget _statsRow() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      color: Colors.grey.shade50,
      child: Row(
        children: [
          Expanded(
            child: _buildStatCard(
              'ทั้งหมด',
              '${stocks.length}',
              Colors.blue.shade50,
              Colors.blue.shade700,
              Icons.inventory_2_outlined,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              'สต็อกต่ำ',
              '${stocks.where((s) => s.quantity <= s.lowThreshold).length}',
              Colors.red.shade50,
              Colors.red.shade700,
              Icons.warning_amber_rounded,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _buildStatCard(
              'ปกติ',
              '${stocks.where((s) => s.quantity > s.lowThreshold).length}',
              Colors.green.shade50,
              Colors.green.shade700,
              Icons.check_circle_outline,
            ),
          ),
        ],
      ),
    );
  }

  // ===== Error Box =====
  Widget _errorBox(String msg) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 56, color: Colors.red.shade300),
          const SizedBox(height: 10),
          Text(msg, textAlign: TextAlign.center),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('ลองใหม่'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.blue.shade700,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _inp(String label, {IconData? icon, String? helper, Color? filledColor}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: icon == null ? null : Icon(icon),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      filled: true,
      fillColor: filledColor ?? Colors.grey.shade50,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    );
  }

  Widget _buildStatCard(String label, String value, Color bgColor, Color textColor, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: textColor.withOpacity(0.2), width: 1),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: textColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: textColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: textColor.withOpacity(0.8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                    letterSpacing: -0.2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===== Grid Cards =====
  Widget _buildStockGrid() {
    final items = _filteredStocks;
    if (items.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _showLowStockOnly ? Icons.check_circle_outline : Icons.inventory_2_outlined,
              size: 64,
              color: Colors.grey.shade300,
            ),
            const SizedBox(height: 14),
            Text(
              _showLowStockOnly ? 'ไม่มีสต็อกต่ำ' : 'ไม่พบรายการสต็อก',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
            ),
            const SizedBox(height: 6),
            Text(
              _showLowStockOnly ? 'สต็อกทั้งหมดอยู่ในระดับปกติ' : 'ลองค้นหาด้วยคำอื่นหรือเพิ่มสต็อกใหม่',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    final width = MediaQuery.of(context).size.width;
    final cross = _calcColumns(width);

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cross,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 3 / 3.9,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final s = items[i];
        final bg = _getStockStatusBg(s);
        final bd = _getStockStatusBorder(s);
        final fg = _getStockStatusFg(s);

        return InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _createOrEdit(edit: s),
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
                // Top area with ribbon + quantity panel
                SizedBox(
                  height: 110,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Container(
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(14),
                              topRight: Radius.circular(14),
                            ),
                            border: Border(
                              bottom: BorderSide(color: bd, width: 1),
                            ),
                          ),
                          child: Center(child: _qtyPanel(s, fg)),
                        ),
                      ),
                      if (s.quantity <= s.lowThreshold)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: _ribbon(label: 'Low stock', bg: Colors.red.shade50, fg: Colors.red.shade700),
                        )
                      else if (s.quantity <= s.lowThreshold * 1.5)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: _ribbon(label: 'Watch', bg: Colors.orange.shade50, fg: Colors.orange.shade700),
                        ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Row(
                          children: [
                            _miniIconButton(
                              icon: Icons.edit_outlined,
                              bg: Colors.blue.shade50,
                              fg: Colors.blue.shade700,
                              onTap: () => _createOrEdit(edit: s),
                            ),
                            const SizedBox(width: 6),
                            _miniIconButton(
                              icon: Icons.delete_outline,
                              bg: Colors.red.shade50,
                              fg: Colors.red.shade700,
                              onTap: () => _confirmDelete(s),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nameOf(s),
                          style: const TextStyle(
                              fontSize: 14, fontWeight: FontWeight.w700, color: Color(0xFF1A1A1A)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.qr_code_2, size: 12, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                s.sku,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _chip(text: '${s.quantity} ${_getUnitLabel(s.unit)}', bg: bg, fg: fg, bd: bd),
                            _chip(
                                text: 'เตือนที่ ${s.lowThreshold}',
                                bg: Colors.grey.shade100,
                                fg: Colors.grey.shade800,
                                bd: Colors.grey.shade300),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  int _calcColumns(double width) {
    if (width >= 1400) return 6;
    if (width >= 1200) return 5;
    if (width >= 992) return 4;
    if (width >= 768) return 3;
    return 2;
  }

  // ===== Small UI helpers for grid =====
  Widget _qtyPanel(StockItemModel s, Color fg) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          s.quantity.toString(),
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w900,
            color: fg,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _getUnitLabel(s.unit),
          style: TextStyle(
            fontSize: 12,
            color: fg.withOpacity(0.9),
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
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

  Widget _miniIconButton({
    required IconData icon,
    required Color bg,
    required Color fg,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(icon, color: fg, size: 16),
        ),
      ),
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
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg ?? Colors.black87),
      ),
    );
  }
}
