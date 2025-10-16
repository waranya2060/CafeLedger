import 'package:flutter/material.dart';
import '../repositories/review_repo.dart';
import '../models/review.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({super.key});
  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  final repo = ReviewRepo();
  bool _loading = true;
  String? _errorText;
  List<ReviewModel> reviews = [];

  // Filter
  final _searchCtl = TextEditingController();
  int? _ratingFilter;

  // Professional palette
  static const Color _accent = Color(0xFF2563EB); // blue-600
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
      final r = await repo.list();
      if (!mounted) return;
      setState(() => reviews = r);
    } catch (e, st) {
      debugPrint('ReviewsPage _load error: $e\n$st');
      if (mounted) {
        setState(() => _errorText = 'โหลดรีวิวไม่สำเร็จ: $e');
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

  List<ReviewModel> get _filteredReviews {
    var result = reviews;

    final q = _searchCtl.text.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result.where((r) {
        final menu = (r.menuName ?? r.menuItemId).toLowerCase();
        final reviewer = r.reviewer.toLowerCase();
        final comment = r.comment.toLowerCase();
        return menu.contains(q) || reviewer.contains(q) || comment.contains(q);
      }).toList();
    }

    if (_ratingFilter != null) {
      result = result.where((r) => r.rating == _ratingFilter).toList();
    }

    return result;
  }

  double get _averageRating {
    if (reviews.isEmpty) return 0;
    final sum = reviews.fold<int>(0, (prev, r) => prev + r.rating);
    return sum / reviews.length;
  }

  String _getRatingLabel(int rating) {
    switch (rating) {
      case 1: return 'แย่มาก';
      case 2: return 'ไม่ดี';
      case 3: return 'ปานกลาง';
      case 4: return 'ดี';
      case 5: return 'ยอดเยี่ยม';
      default: return '';
    }
  }

  // Softer professional rating colors (background)
  Color _ratingBg(int rating) {
    if (rating >= 4) return const Color(0xFFEFFAF3); // green-50
    if (rating == 3) return const Color(0xFFFFF7ED); // amber-50
    return const Color(0xFFFFF1F2);                  // rose-50
  }

  // Foreground text/icon color
  Color _ratingFg(int rating) {
    if (rating >= 4) return const Color(0xFF047857); // green-700
    if (rating == 3) return const Color(0xFFB45309); // amber-700
    return const Color(0xFFB91C1C);                  // rose-700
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
                // Header: clean app-bar style
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: const BoxDecoration(
                    color: _card,
                    border: Border(
                      bottom: BorderSide(color: _border, width: 1),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: const [
                          Text(
                            'รีวิวจากลูกค้า',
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

                      // Search & Filter
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _searchCtl,
                              decoration: InputDecoration(
                                hintText: 'ค้นหาเมนู / ผู้รีวิว / คอมเมนต์...',
                                hintStyle: const TextStyle(color: _muted, fontSize: 13),
                                prefixIcon: const Icon(Icons.search, size: 18, color: _muted),
                                suffixIcon: _searchCtl.text.isEmpty
                                    ? null
                                    : IconButton(
                                        onPressed: () { _searchCtl.clear(); setState(() {}); },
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
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: _card,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: _border),
                            ),
                            child: DropdownButton<int?>(
                              value: _ratingFilter,
                              hint: const Text('ทุกคะแนน', style: TextStyle(fontSize: 13, color: _muted)),
                              underline: const SizedBox(),
                              borderRadius: BorderRadius.circular(10),
                              items: const [
                                DropdownMenuItem<int?>(value: null, child: Text('ทุกคะแนน')),
                                DropdownMenuItem<int?>(value: 5, child: Text('5 ⭐')),
                                DropdownMenuItem<int?>(value: 4, child: Text('4 ⭐')),
                                DropdownMenuItem<int?>(value: 3, child: Text('3 ⭐')),
                                DropdownMenuItem<int?>(value: 2, child: Text('2 ⭐')),
                                DropdownMenuItem<int?>(value: 1, child: Text('1 ⭐')),
                              ],
                              onChanged: (v) => setState(() => _ratingFilter = v),
                            ),
                          ),
                          const SizedBox(width: 10),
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
                        Expanded(child: _stat('ทั้งหมด', '${reviews.length}', const Color(0xFF1F2937))),
                        const SizedBox(width: 10),
                        Expanded(child: _stat('คะแนนเฉลี่ย', _averageRating.toStringAsFixed(1), const Color(0xFF2563EB))),
                        const SizedBox(width: 10),
                        Expanded(child: _stat('5 ดาว', '${reviews.where((r) => r.rating == 5).length}', const Color(0xFF047857))),
                      ],
                    ),
                  ),

                // Content
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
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
        boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2))],
      ),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: color.withOpacity(0.08), borderRadius: BorderRadius.circular(6)),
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
    final data = _filteredReviews;
    if (data.isEmpty) {
      return const Center(child: Text('💬 ยังไม่มีรีวิว', style: TextStyle(color: _muted)));
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: data.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final r = data[i];
        final bg = _ratingBg(r.rating);
        final fg = _ratingFg(r.rating);

        return Container(
          decoration: BoxDecoration(
            color: _card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _border),
            boxShadow: const [BoxShadow(color: Color(0x0F000000), blurRadius: 8, offset: Offset(0, 2))],
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Avatar (initials)
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB), // gray-200
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    r.reviewer.isNotEmpty ? r.reviewer[0].toUpperCase() : '?',
                    style: const TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name + Menu + Rating badge
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(r.reviewer, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: _ink)),
                              const SizedBox(height: 2),
                              Text(
                                r.menuName ?? r.menuItemId,
                                style: const TextStyle(color: _muted, fontSize: 12),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: fg.withOpacity(0.15)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ...List.generate(r.rating, (i) => Icon(Icons.star, size: 14, color: fg)),
                              const SizedBox(width: 6),
                              Text('${r.rating}', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12, color: fg)),
                            ],
                          ),
                        ),
                      ],
                    ),

                    if (r.comment.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF3F4F6), // gray-100
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: _border),
                        ),
                        child: Text(
                          r.comment,
                          style: const TextStyle(fontSize: 13, height: 1.4, color: _ink),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
