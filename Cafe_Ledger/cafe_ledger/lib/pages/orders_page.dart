import 'package:flutter/material.dart';
import '../repositories/order_repo.dart';
import '../models/order.dart';
import 'order_new_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});
  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  final repo = OrderRepo();
  bool _loading = true;
  String? _errorText;
  List<OrderModel> orders = [];

  final _searchCtl = TextEditingController();
  String? _statusFilter;

  // Professional palette
  static const Color _accent = Color(0xFF2563EB); // indigo/blue-600
  static const Color _ink = Color(0xFF111827);    // neutral-900
  static const Color _muted = Color(0xFF6B7280);  // neutral-500
  static const Color _border = Color(0xFFE5E7EB); // neutral-200
  static const Color _card = Colors.white;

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
      final data = await repo.list();
      if (!mounted) return;
      setState(() => orders = data);
    } catch (e, st) {
      debugPrint('OrdersPage _load error: $e\n$st');
      if (mounted) {
        setState(() => _errorText = 'โหลดออเดอร์ไม่สำเร็จ: $e');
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

  List<OrderModel> get _filteredOrders {
    var result = orders;
    final q = _searchCtl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((o) {
        final id = o.id.toLowerCase();
        final payment = (o.paymentMethod ?? '').toLowerCase();
        return id.contains(q) || payment.contains(q);
      }).toList();
    }
    if (_statusFilter != null) {
      result = result.where((o) => o.status == _statusFilter).toList();
    }
    return result;
  }

  // Softer, professional status colors
  Color _statusBg(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return const Color(0xFFEFFAF3); // green-50
      case 'pending':
        return const Color(0xFFFFF7ED); // amber-50
      case 'cancelled':
        return const Color(0xFFFFF1F2); // rose-50
      default:
        return const Color(0xFFF3F4F6); // gray-100
    }
  }

  Color _statusFg(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return const Color(0xFF047857); // green-700
      case 'pending':
        return const Color(0xFFB45309); // amber-700
      case 'cancelled':
        return const Color(0xFFB91C1C); // rose-700
      default:
        return const Color(0xFF374151); // gray-700
    }
  }

  String _getStatusEmoji(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return '✅';
      case 'pending':
        return '⏳';
      case 'cancelled':
        return '❌';
      default:
        return '📋';
    }
  }

  String _getStatusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
        return 'ชำระแล้ว';
      case 'pending':
        return 'รอชำระ';
      case 'cancelled':
        return 'ยกเลิก';
      default:
        return status;
    }
  }

  String _getPaymentEmoji(String? method) {
    if (method == null) return '💰';
    switch (method.toLowerCase()) {
      case 'cash':
        return '💵';
      case 'qr':
        return '📱';
      case 'card':
        return '💳';
      default:
        return '💰';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB), // neutral-50
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1080),
            child: Column(
              children: [
                // Header: clean, app-bar like
                Container(
                  decoration: const BoxDecoration(
                    color: _card,
                    border: Border(
                      bottom: BorderSide(color: _border, width: 1),
                    ),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Column(
                    children: [
                      Row(
                        children: const [
                          Text(
                            'คำสั่งซื้อ',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: _ink,
                              letterSpacing: -0.1,
                            ),
                          ),
                          Spacer(),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          // Search
                          Expanded(
                            child: TextField(
                              controller: _searchCtl,
                              decoration: InputDecoration(
                                hintText: 'ค้นหาเลขออเดอร์ / วิธีจ่าย...',
                                hintStyle: const TextStyle(color: _muted, fontSize: 13),
                                prefixIcon: const Icon(Icons.search, size: 18, color: _muted),
                                suffixIcon: _searchCtl.text.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () {
                                          _searchCtl.clear();
                                          setState(() {});
                                        },
                                        icon: const Icon(Icons.close, size: 16),
                                        color: _muted,
                                      ),
                                filled: true,
                                fillColor: const Color(0xFFF3F4F6), // gray-100
                                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(color: _border),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(color: _border),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: const BorderSide(color: _accent, width: 1.6),
                                ),
                              ),
                              style: const TextStyle(fontSize: 13, color: _ink),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Status filter
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _border),
                            ),
                            child: DropdownButton<String?>(
                              value: _statusFilter,
                              hint: const Text('ทุกสถานะ', style: TextStyle(fontSize: 13, color: _muted)),
                              underline: const SizedBox(),
                              borderRadius: BorderRadius.circular(10),
                              items: const [
                                DropdownMenuItem<String?>(value: null, child: Text('ทุกสถานะ')),
                                DropdownMenuItem(value: 'pending', child: Text('รอชำระ')),
                                DropdownMenuItem(value: 'paid', child: Text('ชำระแล้ว')),
                                DropdownMenuItem(value: 'cancelled', child: Text('ยกเลิก')),
                              ],
                              onChanged: (v) => setState(() => _statusFilter = v),
                            ),
                          ),
                          const SizedBox(width: 10),
                          // Refresh
                          IconButton(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh, size: 18),
                            tooltip: 'รีเฟรช',
                            style: IconButton.styleFrom(
                              backgroundColor: _card,
                              foregroundColor: _accent,
                              padding: const EdgeInsets.all(8),
                              minimumSize: const Size(36, 36),
                              side: const BorderSide(color: _border),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Stats
                if (!_loading && _errorText == null)
                  Container(
                    color: const Color(0xFFF9FAFB),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(child: _stat('ทั้งหมด', '${orders.length}', const Color(0xFF1F2937))),
                        const SizedBox(width: 10),
                        Expanded(child: _stat('รอชำระ', '${orders.where((o) => o.status == 'pending').length}', const Color(0xFFB45309))),
                        const SizedBox(width: 10),
                        Expanded(child: _stat('สำเร็จ', '${orders.where((o) => o.status == 'paid').length}', const Color(0xFF047857))),
                      ],
                    ),
                  ),

                // Content
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorText != null
                          ? Center(child: Text(_errorText!))
                          : _list(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===== Widgets =====
  Widget _stat(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _border),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F000000),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withOpacity(0.08),
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: _muted.withOpacity(0.9), fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(value, style: TextStyle(fontSize: 18, color: color, fontWeight: FontWeight.w800, letterSpacing: -0.2)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _list() {
    final data = _filteredOrders;
    if (data.isEmpty) {
      return const Center(child: Text('📭 ไม่พบรายการออเดอร์', style: TextStyle(color: _muted)));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: data.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final o = data[i];
        final bg = _statusBg(o.status);
        final fg = _statusFg(o.status);

        return Material(
          color: _card,
          elevation: 0,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => OrderNewPage(orderId: o.id)));
              await _load();
            },
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _border),
                boxShadow: const [
                  BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2)),
                ],
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // Status avatar
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(8), border: Border.all(color: bg)),
                    child: Center(child: Text(_getStatusEmoji(o.status), style: const TextStyle(fontSize: 20))),
                  ),
                  const SizedBox(width: 12),

                  // Info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order #${o.id.substring(0, 8)}',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            _badge(text: _getStatusLabel(o.status), fg: fg, bg: bg, bd: fg.withOpacity(0.15)),
                            _badge(text: '฿${o.total.toStringAsFixed(2)}', fg: const Color(0xFF92400E), bg: const Color(0xFFFFFBEB), bd: const Color(0xFFFDE68A)),
                            if (o.paymentMethod != null)
                              _badge(text: '${_getPaymentEmoji(o.paymentMethod)} ${o.paymentMethod!.toUpperCase()}', fg: const Color(0xFF1E40AF), bg: const Color(0xFFEFF6FF), bd: const Color(0xFFBFDBFE)),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Action (delete placeholder)
                  IconButton(
                    onPressed: () {}, // ใส่ลบเมื่อพร้อมใช้งาน
                    icon: const Icon(Icons.delete_outline, size: 18),
                    color: const Color(0xFFDC2626),
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFFFFF1F2),
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(36, 36),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    tooltip: 'ลบ',
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _badge({
    required String text,
    required Color fg,
    required Color bg,
    required Color bd,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: bd),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
      ),
    );
  }
}
