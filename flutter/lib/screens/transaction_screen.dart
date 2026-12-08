import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'notification_screen.dart';
import 'sale_screen.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);
const _ink = Color(0xFF0B2B26);
const _muted = Color(0xFF5A6273);
const _softMuted = Color(0xFF8A9691);

const _waveTotal = <Offset>[
  Offset(0.00, 0.82),
  Offset(0.10, 0.78),
  Offset(0.22, 0.74),
  Offset(0.34, 0.75),
  Offset(0.46, 0.79),
  Offset(0.58, 0.75),
  Offset(0.70, 0.67),
  Offset(0.82, 0.62),
  Offset(0.92, 0.63),
  Offset(1.00, 0.57),
];

const _waveIn = <Offset>[
  Offset(0.00, 0.86),
  Offset(0.10, 0.82),
  Offset(0.20, 0.78),
  Offset(0.28, 0.76),
  Offset(0.36, 0.79),
  Offset(0.44, 0.81),
  Offset(0.52, 0.74),
  Offset(0.60, 0.68),
  Offset(0.66, 0.66),
  Offset(0.74, 0.73),
  Offset(0.80, 0.69),
  Offset(0.88, 0.61),
  Offset(1.00, 0.58),
];

const _waveOut = <Offset>[
  Offset(0.00, 0.86),
  Offset(0.08, 0.82),
  Offset(0.16, 0.78),
  Offset(0.22, 0.77),
  Offset(0.30, 0.79),
  Offset(0.38, 0.82),
  Offset(0.45, 0.78),
  Offset(0.52, 0.72),
  Offset(0.59, 0.66),
  Offset(0.65, 0.63),
  Offset(0.72, 0.67),
  Offset(0.79, 0.72),
  Offset(0.86, 0.65),
  Offset(0.93, 0.59),
  Offset(1.00, 0.58),
];

class TransactionScreen extends StatefulWidget {
  const TransactionScreen({super.key, required this.session});

  final Session session;

  @override
  State<TransactionScreen> createState() => _TransactionScreenState();
}

class _TransactionScreenState extends State<TransactionScreen> {
  static const _filters = ['Semua', 'Pembelian', 'Penjualan', 'Penyesuaian'];

  final _search = TextEditingController();
  bool _loading = true;
  String? _error;
  String _filter = 'Semua';
  List<Map<String, dynamic>> _items = [];
  int _totalIn = 0;
  int _totalOut = 0;
  double _growth = 0;

  bool get _isAdmin => widget.session.user?.role == 'admin';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ApiClient(widget.session);
      final items = <Map<String, dynamic>>[];
      var totalIn = 0;
      var totalOut = 0;

      final saleJson = await api.get('/api/sales?limit=100');
      for (final sale
          in (saleJson['data'] as List).cast<Map<String, dynamic>>()) {
        final id = (sale['id'] as num).toInt();
        final quantity = (sale['total_quantity'] as num?)?.toInt() ?? 0;
        items.add({
          'type': 'sale',
          'category': 'Penjualan',
          'title': 'Penjualan',
          'code': 'INV-${id.toString().padLeft(5, '0')}',
          'date': DateTime.tryParse('${sale['created_at']}')?.toLocal(),
          'amount': (sale['total'] as num).toDouble(),
          'quantity': quantity,
          'status': 'Penjualan',
          'product':
              '${sale['item_count']} jenis • ${sale['total_quantity']} barang',
          'note': null,
          'image_url': sale['image_url'],
        });
      }

      if (_isAdmin) {
        try {
          final movements = await _fetchAllMovements(api);
          for (final move in movements) {
            final type = '${move['type']}';
            final quantity = (move['quantity'] as num?)?.toInt() ?? 0;
            if (type == 'in') {
              totalIn += quantity;
            } else if (type == 'out') {
              totalOut += quantity;
            }
            final note = '${move['note'] ?? ''}';
            final isCancel = note.toLowerCase().contains('pembatalan');
            if (type == 'out') continue;
            final isIn = type == 'in' && !isCancel;
            final isAdjust = type == 'adjust' || isCancel;
            if (!isIn && !isAdjust) continue;
            final id = (move['id'] as num).toInt();
            items.add({
              'type': isIn ? 'in' : 'adjust',
              'category': isIn ? 'Pembelian' : 'Penyesuaian',
              'title': isIn ? 'Pembelian' : 'Penyesuaian Stok',
              'code': '${isIn ? 'PO' : 'ADJ'}-${id.toString().padLeft(5, '0')}',
              'date': DateTime.tryParse('${move['created_at']}')?.toLocal(),
              'amount': 0.0,
              'quantity': quantity,
              'status': isIn ? 'Stok Masuk' : 'Penyesuaian',
              'product': '${move['product_name']}',
              'note': move['note'],
              'image_url': move['image_url'],
            });
          }
        } catch (_) {}
      }

      items.sort((a, b) {
        final dateA = a['date'] as DateTime?;
        final dateB = b['date'] as DateTime?;
        if (dateA == null || dateB == null) return 0;
        return dateB.compareTo(dateA);
      });

      if (!mounted) return;
      setState(() {
        _items = items;
        _totalIn = totalIn;
        _totalOut = totalOut;
        _growth = _calcGrowth(items);
        _loading = false;
      });
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat transaksi';
        _loading = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _fetchAllMovements(ApiClient api) async {
    final all = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final json = await api.get('/api/stock-movements?page=$page&limit=100');
      final data = (json['data'] as List).cast<Map<String, dynamic>>();
      all.addAll(data);
      final meta = json['meta'] as Map?;
      final totalPages = (meta?['total_pages'] as num?)?.toInt() ?? 1;
      if (data.isEmpty || page >= totalPages) break;
      page++;
    }
    return all;
  }

  double _calcGrowth(List<Map<String, dynamic>> items) {
    final now = DateTime.now();
    final currentStart = DateTime(now.year, now.month);
    final previousStart = DateTime(now.year, now.month - 1);
    var current = 0;
    var previous = 0;
    for (final item in items) {
      final date = item['date'] as DateTime?;
      if (date == null) continue;
      if (!date.isBefore(currentStart)) {
        current++;
      } else if (!date.isBefore(previousStart)) {
        previous++;
      }
    }
    if (previous == 0) return current > 0 ? 100 : 0;
    return (current - previous) / previous * 100;
  }

  List<Map<String, dynamic>> get _filtered {
    final keyword = _search.text.trim().toLowerCase();
    return _items.where((item) {
      final matchFilter = _filter == 'Semua' || item['category'] == _filter;
      final text = '${item['title']} ${item['code']} ${item['product']}'
          .toLowerCase();
      final matchSearch = keyword.isEmpty || text.contains(keyword);
      return matchFilter && matchSearch;
    }).toList();
  }

  Future<void> _newSale() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SaleScreen(session: widget.session),
      ),
    );
    if (mounted) await _load();
  }

  void _openNotifications() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NotificationScreen(session: widget.session),
      ),
    );
  }

  String? _imageUrl(Map<String, dynamic> item) {
    final url = '${item['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  void _showDetail(Map<String, dynamic> item) {
    final imageUrl = _imageUrl(item);
    final type = '${item['type']}';
    final qty = (item['quantity'] as num?)?.toInt() ?? 0;
    final rows = [
      'Kode: ${item['code']}',
      'Tanggal: ${_formatDate(item['date'] as DateTime?)}',
      '${item['product']}',
      if (type == 'in') 'Jumlah masuk: +$qty pcs',
      if (type == 'adjust') 'Stok akhir: $qty pcs',
      if (type == 'sale') 'Jumlah barang: $qty pcs',
      'Status: ${item['status']}',
      if ((item['amount'] as num) > 0)
        'Total: ${_rupiah(item['amount'] as num)}',
      if ('${item['note'] ?? ''}'.isNotEmpty) 'Catatan: ${item['note']}',
    ];

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${item['title']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageUrl != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    imageUrl,
                    height: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(row),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _TransactionBgPainter()),
          ),
          SafeArea(
            bottom: false,
            child: RefreshIndicator(
              onRefresh: _load,
              color: _dark,
              backgroundColor: Colors.white,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 12),
                children: [
                  _header(),
                  const SizedBox(height: 14),
                  _greeting(),
                  const SizedBox(height: 8),
                  _searchBar(),
                  const SizedBox(height: 16),
                  _stats(),
                  const SizedBox(height: 16),
                  _filterRow(),
                  const SizedBox(height: 14),
                  ..._content(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        _storeIcon(),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INVENTRA',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                  color: _dark,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Sistem Manajemen\nStok Barang Toko',
                style: TextStyle(fontSize: 11, height: 1.22, color: _muted),
              ),
            ],
          ),
        ),
        _squareAction(
          icon: Icons.notifications_none_rounded,
          onTap: _openNotifications,
        ),
        const SizedBox(width: 8),
        _squareAction(icon: Icons.add_rounded, onTap: _newSale),
      ],
    );
  }

  Widget _squareAction({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _dark.withValues(alpha: 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Icon(icon, color: _dark, size: 24),
        ),
      ),
    );
  }

  Widget _storeIcon() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF08784E).withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: const CustomPaint(painter: _StoreIconPainter()),
    );
  }

  Widget _greeting() {
    return SizedBox(
      height: 96,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            top: 0,
            right: 150,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Halo, Selamat Datang!',
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 27,
                        fontWeight: FontWeight.w800,
                        color: _ink,
                        height: 1.05,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Kelola transaksi dan stok barang\ndengan lebih mudah.',
                  style: TextStyle(fontSize: 12.5, height: 1.35, color: _muted),
                ),
                const SizedBox(height: 6),
                Container(
                  width: 76,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2FA86C),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            right: 16,
            top: 0,
            width: 96,
            height: 92,
            child: const CustomPaint(painter: _HeaderIllustrationPainter()),
          ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: TextField(
        controller: _search,
        onChanged: (_) => setState(() {}),
        style: const TextStyle(fontSize: 14, color: _ink),
        decoration: const InputDecoration(
          hintText: 'Cari transaksi...',
          hintStyle: TextStyle(color: Color(0xFF9AA6A0), fontSize: 14),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: Color(0xFF7C8698),
            size: 24,
          ),
          filled: false,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: EdgeInsets.symmetric(vertical: 17),
        ),
      ),
    );
  }

  Widget _stats() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            icon: Icons.shopping_cart_rounded,
            iconBg: const Color(0xFF0A8B57),
            iconColor: Colors.white,
            colors: const [Color(0xFFD2F4E4), Color(0xFFC6EFDB)],
            label: 'Total Transaksi',
            labelColor: const Color(0xFF3F6B5C),
            value: '${_items.length}',
            valueColor: _ink,
            lineColor: const Color(0xFF2FA86C),
            wavePoints: _waveTotal,
            waveFillStart: const Color(0xFFC4EFD9),
            waveFillEnd: const Color(0xFF8FDDB8),
            waveLine: false,
            badge: _growthBadge(),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.inventory_2_rounded,
            iconBg: const Color(0xFFC6F0DA),
            iconColor: const Color(0xFF068B52),
            colors: const [Color(0xFFEDFBF4), Color(0xFFF9FFFB)],
            label: 'Stok Masuk',
            labelColor: const Color(0xFF3F6B5C),
            value: '+$_totalIn',
            valueUnit: ' pcs',
            valueColor: _ink,
            lineColor: const Color(0xFF8EDFB7),
            wavePoints: _waveIn,
            waveFillStart: const Color(0xFFDFF7EB),
            waveFillEnd: const Color(0xFFBFEED8),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _statCard(
            icon: Icons.inventory_2_rounded,
            iconBg: const Color(0xFFFEDDAA),
            iconColor: const Color(0xFFC0600A),
            colors: const [Color(0xFFFFF6E6), Color(0xFFFEF3E0)],
            label: 'Stok Keluar',
            labelColor: const Color(0xFF7A5B2E),
            value: '-$_totalOut',
            valueUnit: ' pcs',
            valueColor: _ink,
            lineColor: const Color(0xFFF2B968),
            wavePoints: _waveOut,
            waveFillStart: const Color(0xFFFFEACB),
            waveFillEnd: const Color(0xFFFEDBA5),
          ),
        ),
      ],
    );
  }

  Widget _growthBadge() {
    final positive = _growth >= 0;
    final color = positive ? const Color(0xFF0E8A5F) : const Color(0xFFC2410C);
    final sign = positive ? '+' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: positive ? const Color(0xFFCCF3E1) : const Color(0xFFFFE1CC),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            positive ? Icons.trending_up_rounded : Icons.trending_down_rounded,
            size: 12,
            color: color,
          ),
          const SizedBox(width: 2),
          Text(
            '$sign${_growth.toStringAsFixed(0)}%',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required List<Color> colors,
    required String label,
    required Color labelColor,
    required String value,
    String valueUnit = '',
    required Color valueColor,
    required Color lineColor,
    required List<Offset> wavePoints,
    required Color waveFillStart,
    required Color waveFillEnd,
    bool waveLine = true,
    Widget? badge,
  }) {
    return Container(
      height: 82,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _CardWavePainter(
                points: wavePoints,
                fillStart: waveFillStart,
                fillEnd: waveFillEnd,
                lineColor: lineColor,
                showLine: waveLine,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 22, color: iconColor),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1.15,
                            fontWeight: FontWeight.w600,
                            color: labelColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: value,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: valueColor,
                                  height: 1,
                                ),
                              ),
                              if (valueUnit.isNotEmpty)
                                TextSpan(
                                  text: valueUnit,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: valueColor,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (badge != null)
                        Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: badge,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterRow() {
    return Row(
      children: [
        for (var i = 0; i < _filters.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(child: _filterChip(_filters[i])),
        ],
      ],
    );
  }

  Widget _filterChip(String label) {
    final selected = _filter == label;
    final icon = switch (label) {
      'Semua' => Icons.format_list_bulleted_rounded,
      'Pembelian' => Icons.sell_rounded,
      'Penjualan' => Icons.sell_rounded,
      _ => Icons.sync_rounded,
    };
    return GestureDetector(
      onTap: () => setState(() => _filter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 40,
        decoration: BoxDecoration(
          color: selected ? _dark : Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: selected ? 0.14 : 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: selected ? Colors.white : _dark),
                const SizedBox(width: 4),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : _dark,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content() {
    if (_loading) {
      return const [
        SizedBox(height: 60),
        Center(child: CircularProgressIndicator(color: _dark)),
      ];
    }
    if (_error != null) {
      return [_errorView()];
    }
    final filtered = _filtered;
    if (filtered.isEmpty) {
      return [_emptyView()];
    }
    return [for (final item in filtered) _transactionTile(item)];
  }

  Widget _emptyView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: const [
          Icon(Icons.receipt_long_outlined, size: 48, color: Color(0xFF9AA6A0)),
          SizedBox(height: 12),
          Text(
            'Tidak ada transaksi',
            textAlign: TextAlign.center,
            style: TextStyle(color: _softMuted),
          ),
        ],
      ),
    );
  }

  Widget _transactionTile(Map<String, dynamic> item) {
    final type = '${item['type']}';
    final imageUrl = _imageUrl(item);
    final fallbackIcon = switch (type) {
      'sale' => Icons.shopping_cart_rounded,
      'in' => Icons.inventory_2_rounded,
      _ => Icons.tune_rounded,
    };
    final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
    final valueText = switch (type) {
      'in' => '+$quantity pcs',
      'sale' => '-$quantity pcs',
      _ => 'Stok $quantity',
    };
    final valueColor = switch (type) {
      'in' => const Color(0xFF0B7A4F),
      'sale' => const Color(0xFF1D6FD6),
      _ => const Color(0xFFB45309),
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _showDetail(item),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 56,
                  height: 56,
                  color: _bg,
                  child: imageUrl == null
                      ? Icon(fallbackIcon, color: _green, size: 26)
                      : Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              Icon(fallbackIcon, color: _green, size: 26),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item['title']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item['code']}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF7C8698),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 11,
                          color: Color(0xFF9AA6A0),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _formatDate(item['date'] as DateTime?),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF9AA6A0),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _statusPill('${item['status']}'),
                  const SizedBox(height: 6),
                  Text(
                    valueText,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: valueColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 2),
              const Icon(
                Icons.chevron_right_rounded,
                color: Color(0xFF9AA6A0),
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill(String status) {
    final Color bg;
    final Color fg;
    final IconData icon;

    if (status == 'Stok Masuk') {
      bg = const Color(0xFFDDF5E9);
      fg = const Color(0xFF0E8A5F);
      icon = Icons.check_circle_rounded;
    } else if (status == 'Penjualan') {
      bg = const Color(0xFFE2EEFE);
      fg = const Color(0xFF1D6FD6);
      icon = Icons.shopping_cart_rounded;
    } else {
      bg = const Color(0xFFFEF1D8);
      fg = const Color(0xFFB45309);
      icon = Icons.tune_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: fg),
          const SizedBox(width: 3),
          Text(
            status,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '-';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    String two(int number) => number.toString().padLeft(2, '0');
    return '${date.day} ${months[date.month - 1]} ${date.year} • '
        '${two(date.hour)}:${two(date.minute)}';
  }

  String _rupiah(num value) {
    final digits = value.toStringAsFixed(0);
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return 'Rp $buffer';
  }

  Widget _errorView() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60),
      child: Column(
        children: [
          const Icon(Icons.wifi_off, size: 48, color: Color(0xFF9AA6A0)),
          const SizedBox(height: 12),
          Text(_error ?? 'Gagal memuat transaksi', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _TransactionBgPainter extends CustomPainter {
  const _TransactionBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;
    final waveH = math.min(w, h * 0.5);

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF6FCF9), Color(0xFFE6F7EF)],
        ).createShader(rect),
    );

    final pale = Path()
      ..moveTo(w * 0.28, 0)
      ..lineTo(w * 0.80, 0)
      ..cubicTo(
        w * 0.82,
        waveH * 0.10,
        w * 0.74,
        waveH * 0.19,
        w * 0.63,
        waveH * 0.22,
      )
      ..cubicTo(
        w * 0.53,
        waveH * 0.25,
        w * 0.43,
        waveH * 0.23,
        w * 0.39,
        waveH * 0.17,
      )
      ..cubicTo(
        w * 0.35,
        waveH * 0.11,
        w * 0.33,
        waveH * 0.04,
        w * 0.28,
        0,
      )
      ..close();
    canvas.drawPath(
      pale,
      Paint()..color = const Color(0xFFD9F4E7).withValues(alpha: 0.55),
    );

    final lightMint = Path()
      ..moveTo(w * 0.50, 0)
      ..lineTo(w * 1.05, 0)
      ..lineTo(w * 1.05, waveH * 0.40)
      ..cubicTo(
        w * 0.97,
        waveH * 0.34,
        w * 0.90,
        waveH * 0.31,
        w * 0.82,
        waveH * 0.32,
      )
      ..cubicTo(
        w * 0.74,
        waveH * 0.33,
        w * 0.68,
        waveH * 0.29,
        w * 0.62,
        waveH * 0.24,
      )
      ..cubicTo(
        w * 0.57,
        waveH * 0.20,
        w * 0.53,
        waveH * 0.10,
        w * 0.50,
        0,
      )
      ..close();
    canvas.drawPath(lightMint, Paint()..color = const Color(0xFFBCEBD4));

    final cornerWave = Path()
      ..moveTo(w * 0.55, 0)
      ..lineTo(w * 1.05, 0)
      ..lineTo(w * 1.05, waveH * 0.24)
      ..cubicTo(
        w * 0.99,
        waveH * 0.23,
        w * 0.94,
        waveH * 0.19,
        w * 0.88,
        waveH * 0.20,
      )
      ..cubicTo(
        w * 0.82,
        waveH * 0.21,
        w * 0.77,
        waveH * 0.17,
        w * 0.71,
        waveH * 0.14,
      )
      ..cubicTo(
        w * 0.65,
        waveH * 0.11,
        w * 0.59,
        waveH * 0.05,
        w * 0.55,
        0,
      )
      ..close();
    canvas.drawPath(
      cornerWave,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF5FCB9C), Color(0xFF2E9E6C)],
        ).createShader(Rect.fromLTWH(w * 0.55, 0, w * 0.5, w * 0.26)),
    );

    canvas.drawCircle(
      Offset(w * 0.02, h * 0.55),
      w * 0.34,
      Paint()..color = const Color(0xFFBCEBD3).withValues(alpha: 0.2),
    );
    canvas.drawCircle(
      Offset(w * 0.98, h * 0.72),
      w * 0.3,
      Paint()..color = const Color(0xFF9FE0C2).withValues(alpha: 0.16),
    );

    final bottomLight = Path()
      ..moveTo(0, h - w * 0.20)
      ..cubicTo(
        w * 0.10,
        h - w * 0.14,
        w * 0.24,
        h - w * 0.09,
        w * 0.38,
        h - w * 0.12,
      )
      ..cubicTo(
        w * 0.52,
        h - w * 0.15,
        w * 0.60,
        h - w * 0.21,
        w * 0.72,
        h - w * 0.16,
      )
      ..cubicTo(
        w * 0.84,
        h - w * 0.11,
        w * 0.93,
        h - w * 0.13,
        w,
        h - w * 0.15,
      )
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      bottomLight,
      Paint()..color = const Color(0xFFC9EFD9).withValues(alpha: 0.9),
    );

    final bottomMid = Path()
      ..moveTo(w * 0.34, h)
      ..cubicTo(
        w * 0.46,
        h - w * 0.05,
        w * 0.58,
        h - w * 0.09,
        w * 0.70,
        h - w * 0.09,
      )
      ..cubicTo(
        w * 0.82,
        h - w * 0.09,
        w * 0.90,
        h - w * 0.13,
        w,
        h - w * 0.15,
      )
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomMid,
      Paint()..color = const Color(0xFF7FD3AA).withValues(alpha: 0.95),
    );

    final bottomDark = Path()
      ..moveTo(w * 0.72, h)
      ..cubicTo(
        w * 0.80,
        h - w * 0.02,
        w * 0.88,
        h - w * 0.07,
        w * 0.94,
        h - w * 0.09,
      )
      ..cubicTo(
        w * 0.97,
        h - w * 0.10,
        w * 0.99,
        h - w * 0.11,
        w,
        h - w * 0.12,
      )
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(bottomDark, Paint()..color = const Color(0xFF2E9E6C));
  }

  @override
  bool shouldRepaint(covariant _TransactionBgPainter oldDelegate) => true;
}

class _HeaderIllustrationPainter extends CustomPainter {
  const _HeaderIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final glowCenter = Offset(w * 0.5, h * 0.48);
    final glowRadius = w * 0.4;
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF8FDDB8).withValues(alpha: 0.55),
            const Color(0xFF8FDDB8).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );
    canvas.drawCircle(
      glowCenter,
      glowRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            Colors.white.withValues(alpha: 0.30),
            Colors.white.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: glowRadius)),
    );

    canvas.drawCircle(
      Offset(w * 0.16, h * 0.28),
      w * 0.085,
      Paint()..color = Colors.white.withValues(alpha: 0.16),
    );
    canvas.drawCircle(
      Offset(w * 0.88, h * 0.36),
      w * 0.055,
      Paint()..color = const Color(0xFFFFE2B6).withValues(alpha: 0.3),
    );

    void leaf(
      Offset base,
      double length,
      double width,
      double angle,
      Color color,
    ) {
      canvas.save();
      canvas.translate(base.dx, base.dy);
      canvas.rotate(angle);
      final path = Path()
        ..moveTo(0, 0)
        ..cubicTo(
          width * 0.62,
          -length * 0.28,
          width * 0.5,
          -length * 0.74,
          0,
          -length,
        )
        ..cubicTo(
          -width * 0.5,
          -length * 0.74,
          -width * 0.62,
          -length * 0.28,
          0,
          0,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(
        Path()
          ..moveTo(0, -length * 0.08)
          ..quadraticBezierTo(width * 0.08, -length * 0.5, 0, -length * 0.9),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.24)
          ..style = PaintingStyle.stroke
          ..strokeWidth = length * 0.03
          ..strokeCap = StrokeCap.round,
      );
      canvas.restore();
    }

    final waveOne = Path()
      ..moveTo(-w * 0.2, h * 0.82)
      ..cubicTo(w * 0.12, h * 0.68, w * 0.34, h * 0.78, w * 0.58, h * 0.74)
      ..cubicTo(w * 0.82, h * 0.7, w * 1.02, h * 0.8, w * 1.25, h * 0.72)
      ..lineTo(w * 1.25, h * 0.82)
      ..cubicTo(w * 1.02, h * 0.9, w * 0.82, h * 0.8, w * 0.58, h * 0.84)
      ..cubicTo(w * 0.34, h * 0.88, w * 0.12, h * 0.78, -w * 0.2, h * 0.92)
      ..close();
    canvas.drawPath(
      waveOne,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.white.withValues(alpha: 0.0),
            Colors.white.withValues(alpha: 0.26),
            Colors.white.withValues(alpha: 0.04),
          ],
        ).createShader(Rect.fromLTWH(-w * 0.2, h * 0.6, w * 1.5, h * 0.4)),
    );

    final waveTwo = Path()
      ..moveTo(-w * 0.15, h * 0.92)
      ..cubicTo(w * 0.2, h * 0.78, w * 0.45, h * 0.9, w * 0.68, h * 0.84)
      ..cubicTo(w * 0.9, h * 0.78, w * 1.05, h * 0.9, w * 1.2, h * 0.82)
      ..lineTo(w * 1.2, h * 0.9)
      ..cubicTo(w * 1.05, h * 0.98, w * 0.9, h * 0.86, w * 0.68, h * 0.92)
      ..cubicTo(w * 0.45, h * 0.98, w * 0.2, h * 0.86, -w * 0.15, h * 1.02)
      ..close();
    canvas.drawPath(
      waveTwo,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFF7FD3AA).withValues(alpha: 0.0),
            const Color(0xFF7FD3AA).withValues(alpha: 0.24),
            const Color(0xFF7FD3AA).withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(-w * 0.2, h * 0.7, w * 1.5, h * 0.4)),
    );

    leaf(
      Offset(w * 0.08, h * 0.66),
      w * 0.34,
      w * 0.13,
      -1.05,
      const Color(0xFF1F7A58).withValues(alpha: 0.85),
    );
    leaf(
      Offset(w * 0.14, h * 0.76),
      w * 0.28,
      w * 0.11,
      -0.55,
      const Color(0xFF56C692).withValues(alpha: 0.9),
    );
    leaf(
      Offset(w * 0.9, h * 0.6),
      w * 0.34,
      w * 0.13,
      1.05,
      const Color(0xFF2E9E6C).withValues(alpha: 0.9),
    );
    leaf(
      Offset(w * 0.84, h * 0.74),
      w * 0.26,
      w * 0.1,
      0.55,
      const Color(0xFF7BCB9E).withValues(alpha: 0.9),
    );
    leaf(
      Offset(w * 0.28, h * 0.44),
      w * 0.26,
      w * 0.1,
      -0.9,
      const Color(0xFF56C692).withValues(alpha: 0.85),
    );
    leaf(
      Offset(w * 0.74, h * 0.44),
      w * 0.26,
      w * 0.1,
      0.9,
      const Color(0xFF3CB47F).withValues(alpha: 0.85),
    );

    final waveLinePaint = Paint()
      ..color = const Color(0xFF2E9E6C).withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.018
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(-w * 0.1, h * 0.88)
        ..cubicTo(w * 0.2, h * 0.8, w * 0.42, h * 0.9, w * 0.66, h * 0.84)
        ..cubicTo(w * 0.88, h * 0.78, w * 1.02, h * 0.9, w * 1.18, h * 0.83),
      waveLinePaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-w * 0.08, h * 0.96)
        ..cubicTo(w * 0.22, h * 0.88, w * 0.46, h * 0.98, w * 0.7, h * 0.91)
        ..cubicTo(w * 0.9, h * 0.86, w * 1.02, h * 0.96, w * 1.16, h * 0.9),
      waveLinePaint,
    );

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.52, h * 0.86),
        width: w * 0.64,
        height: h * 0.12,
      ),
      Paint()
        ..color = const Color(0xFF06412C).withValues(alpha: 0.22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, w * 0.04),
    );

    final handle = Path()
      ..moveTo(w * 0.34, h * 0.5)
      ..cubicTo(w * 0.35, h * 0.2, w * 0.44, h * 0.12, w * 0.52, h * 0.12)
      ..cubicTo(w * 0.6, h * 0.12, w * 0.69, h * 0.2, w * 0.7, h * 0.5);
    canvas.drawPath(
      handle,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.075
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      handle,
      Paint()
        ..color = const Color(0xFF0B6B4A).withValues(alpha: 0.92)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.042
        ..strokeCap = StrokeCap.round,
    );

    final body = Path()
      ..moveTo(w * 0.22, h * 0.42)
      ..lineTo(w * 0.74, h * 0.42)
      ..quadraticBezierTo(w * 0.78, h * 0.42, w * 0.785, h * 0.47)
      ..lineTo(w * 0.755, h * 0.85)
      ..quadraticBezierTo(w * 0.75, h * 0.89, w * 0.71, h * 0.89)
      ..lineTo(w * 0.29, h * 0.89)
      ..quadraticBezierTo(w * 0.25, h * 0.89, w * 0.245, h * 0.85)
      ..lineTo(w * 0.215, h * 0.47)
      ..quadraticBezierTo(w * 0.21, h * 0.42, w * 0.22, h * 0.42)
      ..close();
    final bodyRect = Rect.fromLTWH(w * 0.2, h * 0.4, w * 0.6, h * 0.5);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF7EC), Color(0xFFFFE0B3)],
        ).createShader(bodyRect),
    );

    final side = Path()
      ..moveTo(w * 0.58, h * 0.42)
      ..lineTo(w * 0.74, h * 0.42)
      ..quadraticBezierTo(w * 0.78, h * 0.42, w * 0.785, h * 0.47)
      ..lineTo(w * 0.755, h * 0.85)
      ..quadraticBezierTo(w * 0.75, h * 0.89, w * 0.71, h * 0.89)
      ..lineTo(w * 0.62, h * 0.89)
      ..close();
    canvas.drawPath(
      side,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            const Color(0xFFF0B166).withValues(alpha: 0.0),
            const Color(0xFFDE9442).withValues(alpha: 0.42),
          ],
        ).createShader(bodyRect),
    );

    final opening = Path()
      ..moveTo(w * 0.25, h * 0.44)
      ..quadraticBezierTo(w * 0.48, h * 0.39, w * 0.73, h * 0.44)
      ..quadraticBezierTo(w * 0.48, h * 0.49, w * 0.25, h * 0.44)
      ..close();
    canvas.drawPath(
      opening,
      Paint()..color = const Color(0xFFD98B39).withValues(alpha: 0.32),
    );

    final highlight = Path()
      ..moveTo(w * 0.28, h * 0.5)
      ..quadraticBezierTo(w * 0.34, h * 0.66, w * 0.3, h * 0.84)
      ..lineTo(w * 0.38, h * 0.84)
      ..quadraticBezierTo(w * 0.41, h * 0.64, w * 0.36, h * 0.5)
      ..close();
    canvas.drawPath(
      highlight,
      Paint()..color = Colors.white.withValues(alpha: 0.32),
    );

    canvas.drawLine(
      Offset(w * 0.7, h * 0.29),
      Offset(w * 0.7, h * 0.36),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.6)
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );
    final tag = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.62, h * 0.35, w * 0.16, h * 0.11),
      Radius.circular(w * 0.03),
    );
    canvas.drawRRect(tag, Paint()..color = Colors.white.withValues(alpha: 0.88));
    canvas.drawLine(
      Offset(w * 0.66, h * 0.39),
      Offset(w * 0.74, h * 0.39),
      Paint()
        ..color = const Color(0xFF0B6B4A).withValues(alpha: 0.3)
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );

    leaf(
      Offset(w * 0.2, h * 0.95),
      w * 0.22,
      w * 0.09,
      -1.1,
      const Color(0xFF66CB9A).withValues(alpha: 0.92),
    );
    leaf(
      Offset(w * 0.8, h * 0.93),
      w * 0.2,
      w * 0.08,
      1.05,
      const Color(0xFF44B884).withValues(alpha: 0.92),
    );

    _sparkle(
      canvas,
      Offset(w * 0.17, h * 0.2),
      w * 0.055,
      Colors.white.withValues(alpha: 0.72),
    );
    _sparkle(
      canvas,
      Offset(w * 0.86, h * 0.58),
      w * 0.04,
      Colors.white.withValues(alpha: 0.6),
    );
    _sparkle(
      canvas,
      Offset(w * 0.22, h * 0.7),
      w * 0.035,
      Colors.white.withValues(alpha: 0.5),
    );
  }

  void _sparkle(Canvas canvas, Offset center, double radius, Color color) {
    final path = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy - radius * 0.18,
        center.dx + radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx + radius * 0.18,
        center.dy + radius * 0.18,
        center.dx,
        center.dy + radius,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy + radius * 0.18,
        center.dx - radius,
        center.dy,
      )
      ..quadraticBezierTo(
        center.dx - radius * 0.18,
        center.dy - radius * 0.18,
        center.dx,
        center.dy - radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _HeaderIllustrationPainter oldDelegate) => false;
}

class _StoreIconPainter extends CustomPainter {
  const _StoreIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    final squircle = _squirclePath(rect, 4.2);
    canvas.drawPath(
      squircle,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF08A066), Color(0xFF067A4F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    canvas.save();
    canvas.scale(w / 100, h / 100);

    final white = Paint()..color = Colors.white;

    final awning = Path()
      ..moveTo(30.5, 27)
      ..lineTo(72.5, 27)
      ..quadraticBezierTo(75.5, 27, 77, 31.5)
      ..lineTo(78, 44.5)
      ..arcToPoint(
        const Offset(64.5, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(51, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(37.5, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(24, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..lineTo(25, 31.5)
      ..quadraticBezierTo(26.5, 27, 30.5, 27)
      ..close();

    final slits = Path()
      ..addPath(_slit(40.5, 37), Offset.zero)
      ..addPath(_slit(51, 51), Offset.zero)
      ..addPath(_slit(61.5, 65), Offset.zero);

    final awningWithSlits = Path.combine(
      PathOperation.difference,
      awning,
      slits,
    );
    canvas.drawPath(awningWithSlits, white);

    final bodyPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = Path()
      ..moveTo(30.5, 51)
      ..lineTo(30.5, 73)
      ..quadraticBezierTo(30.5, 76.5, 34, 76.5)
      ..lineTo(68, 76.5)
      ..quadraticBezierTo(71.5, 76.5, 71.5, 73)
      ..lineTo(71.5, 51);
    canvas.drawPath(body, bodyPaint);

    final counter = Path()
      ..moveTo(32, 63.5)
      ..lineTo(59, 63.5);
    canvas.drawPath(counter, bodyPaint);

    canvas.restore();
  }

  Path _slit(double topCx, double bottomCx) {
    return Path()
      ..moveTo(topCx - 1.8, 34)
      ..lineTo(topCx + 1.8, 34)
      ..lineTo(bottomCx + 2.0, 47)
      ..quadraticBezierTo(bottomCx + 2.0, 48.5, bottomCx, 48.5)
      ..quadraticBezierTo(bottomCx - 2.0, 48.5, bottomCx - 2.0, 47)
      ..lineTo(topCx - 1.8, 34)
      ..close();
  }

  Path _squirclePath(Rect rect, double n) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final a = rect.width / 2;
    final b = rect.height / 2;
    final path = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final t = 2 * math.pi * i / steps;
      final ct = math.cos(t);
      final st = math.sin(t);
      final px = cx + a * ct.sign * math.pow(ct.abs(), 2 / n).toDouble();
      final py = cy + b * st.sign * math.pow(st.abs(), 2 / n).toDouble();
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _StoreIconPainter oldDelegate) => false;
}

class _CardWavePainter extends CustomPainter {
  const _CardWavePainter({
    required this.points,
    required this.fillStart,
    required this.fillEnd,
    required this.lineColor,
    required this.showLine,
  });

  final List<Offset> points;
  final Color fillStart;
  final Color fillEnd;
  final Color lineColor;
  final bool showLine;

  Path _wave(Size size) {
    final pts = [
      for (final p in points) Offset(p.dx * size.width, p.dy * size.height),
    ];
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length - 1; i++) {
      final current = pts[i];
      final next = pts[i + 1];
      final mid = Offset(
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
      path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
    }
    path.lineTo(pts.last.dx, pts.last.dy);
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final line = _wave(size);
    final fill = Path.from(line)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [fillStart, fillEnd],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    if (showLine) {
      canvas.drawPath(
        line,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.5, w * 0.012)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CardWavePainter oldDelegate) =>
      oldDelegate.points != points ||
      oldDelegate.fillStart != fillStart ||
      oldDelegate.fillEnd != fillEnd ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.showLine != showLine;
}
