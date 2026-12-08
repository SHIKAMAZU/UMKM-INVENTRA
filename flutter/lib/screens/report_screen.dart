import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);
const _mint = Color(0xFFDDF4E8);
const _ink = Color(0xFF16202E);
const _muted = Color(0xFF667085);

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, required this.session});

  final Session session;

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  bool _loading = true;
  String? _error;
  int _products = 0;
  int _stock = 0;
  int _low = 0;
  List<Map<String, dynamic>> _lowProducts = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ApiClient(widget.session);
      final productJson = await api.get('/api/products?limit=100');
      final products = (productJson['data'] as List)
          .cast<Map<String, dynamic>>();

      final lowProducts =
          products
              .where(
                (item) =>
                    (item['stock'] as num).toInt() <=
                    (item['min_stock'] as num).toInt(),
              )
              .toList()
            ..sort(
              (a, b) => (a['stock'] as num).toInt().compareTo(
                (b['stock'] as num).toInt(),
              ),
            );

      if (!mounted) return;
      setState(() {
        _products =
            (productJson['meta']?['total'] as num?)?.toInt() ?? products.length;
        _stock = products.fold(
          0,
          (sum, item) => sum + (item['stock'] as num).toInt(),
        );
        _low = lowProducts.length;
        _lowProducts = lowProducts;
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
        _error = 'Gagal memuat laporan';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF5),
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _ReportBgPainter()),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: _header(),
                ),
                const SizedBox(height: 18),
                Expanded(child: _body()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _backButton(),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Laporan',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: _dark,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Ringkasan data toko Anda hari ini',
                style: TextStyle(
                  fontSize: 13,
                  color: Color(0xFF5B6B7C),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Padding(padding: const EdgeInsets.only(top: 6), child: _barChart()),
      ],
    );
  }

  Widget _backButton() {
    return InkWell(
      onTap: () => Navigator.maybePop(context),
      borderRadius: BorderRadius.circular(22),
      child: const SizedBox(
        width: 40,
        height: 40,
        child: Icon(Icons.arrow_back_rounded, color: _green, size: 26),
      ),
    );
  }

  Widget _barChart() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        _bar(14),
        const SizedBox(width: 5),
        _bar(25),
        const SizedBox(width: 5),
        _bar(38),
      ],
    );
  }

  Widget _bar(double height) {
    return Container(
      width: 10,
      height: height,
      decoration: BoxDecoration(
        color: const Color(0xFF5FB57B),
        borderRadius: BorderRadius.circular(3.5),
      ),
    );
  }

  Widget _body() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return _errorView();
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
        children: [
          _statsGrid(),
          const SizedBox(height: 18),
          _stockHealthCard(),
          const SizedBox(height: 18),
          _lowStockCard(),
        ],
      ),
    );
  }

  Widget _statsGrid() {
    final avgStock = _products == 0 ? 0 : (_stock / _products).round();

    return Column(
      children: [
        Row(
          children: [
            _statCard(
              Icons.inventory_2_outlined,
              _green,
              const Color(0xFFDFF3E6),
              '$_products',
              'Total Produk',
            ),
            const SizedBox(width: 14),
            _statCard(
              Icons.layers_outlined,
              const Color(0xFF2F76D2),
              const Color(0xFFE3EDFB),
              '$_stock',
              'Total Stok',
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            _statCard(
              Icons.warning_amber_rounded,
              const Color(0xFFF0A020),
              const Color(0xFFFDF0D5),
              '$_low',
              'Stok Menipis',
            ),
            const SizedBox(width: 14),
            _statCard(
              Icons.straighten,
              const Color(0xFF8B5CF6),
              const Color(0xFFEDE7FD),
              '$avgStock',
              'Rata-rata Stok',
            ),
          ],
        ),
      ],
    );
  }

  Widget _statCard(
    IconData icon,
    Color accent,
    Color tint,
    String value,
    String label,
  ) {
    return Expanded(
      child: Container(
        height: 150,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B5D4E).withValues(alpha: 0.06),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(painter: _CornerWavePainter(tint)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tint,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(icon, color: accent, size: 24),
                      ),
                      Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: tint.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.trending_up_rounded,
                          color: accent,
                          size: 17,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      color: _ink,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                      color: _muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stockHealthCard() {
    final safe = (_products - _low).clamp(0, _products);
    final ratio = _products == 0 ? 0.0 : safe / _products;
    final healthy = _products == 0 || _low == 0;
    final accent = healthy ? _green : const Color(0xFFF0A020);
    final percent = _products == 0 ? 0 : (ratio * 100).round();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFEAF7EE),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFC7E8D2)),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CornerWavePainter(const Color(0xFFCBEDD5)),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _healthIcon(),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kesehatan Stok',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: _ink,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Persentase produk dengan stok aman',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF5B6B7C),
                              height: 1.25,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: _mint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '$percent%',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 24,
                          color: accent,
                          height: 1,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 10,
                    backgroundColor: const Color(0xFFCFE9D7),
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _products == 0
                            ? 'Belum ada produk untuk dinilai.'
                            : healthy
                            ? 'Semua ($safe) produk stoknya masih aman.'
                            : '$safe dari $_products produk aman, $_low perlu segera restok.',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: Color(0xFF3F4A5A),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _healthIcon() {
    return SizedBox(
      width: 58,
      height: 58,
      child: Stack(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: const BoxDecoration(
              color: Color(0xFFD8F0DE),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              color: _green,
              size: 28,
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 21,
              height: 21,
              decoration: BoxDecoration(
                color: _green,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFEAF7EE), width: 2),
              ),
              child: const Icon(Icons.check, color: Colors.white, size: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _lowStockCard() {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _CornerWavePainter(const Color(0xFFFBDDE0)),
              ),
            ),
          ),
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: Color(0xFFFDE2E1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: Color(0xFFE24A4A),
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Produk Stok Menipis',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                              color: _ink,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Segera lakukan restok',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF5B6B7C),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: _lowProducts.isEmpty
                            ? _mint
                            : const Color(0xFFFDE2E2),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        '${_lowProducts.length}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: _lowProducts.isEmpty
                              ? _green
                              : const Color(0xFFB91C1C),
                          height: 1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (_lowProducts.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(18, 0, 18, 20),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_rounded, color: _green, size: 20),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Semua stok barang masih aman.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: Color(0xFF3F4A5A),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                for (final product in _lowProducts) _lowStockItem(product),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lowStockItem(Map<String, dynamic> product) {
    final stock = (product['stock'] as num).toInt();
    final minStock = (product['min_stock'] as num).toInt();
    final ratio = minStock == 0 ? 0.0 : (stock / minStock).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.inventory_2_outlined,
                  color: _dark,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                    Text(
                      '${product['sku']}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF9CA3AF),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$stock',
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Color(0xFFB91C1C),
                ),
              ),
              Text(
                ' / $minStock',
                style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F5F9),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFFEF4444),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.wifi_off, size: 48, color: Color(0xFF6B7280)),
          const SizedBox(height: 12),
          Text(_error ?? 'Gagal memuat laporan'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _ReportBgPainter extends CustomPainter {
  const _ReportBgPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE7F5EB), Color(0xFFF2FAF5), Color(0xFFF7FCF8)],
          stops: [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    final topRight = Path()
      ..moveTo(w * 0.42, -1)
      ..lineTo(w + 1, -1)
      ..lineTo(w + 1, h * 0.30)
      ..cubicTo(w * 0.92, h * 0.30, w * 0.86, h * 0.21, w * 0.78, h * 0.17)
      ..cubicTo(w * 0.68, h * 0.12, w * 0.60, h * 0.17, w * 0.52, h * 0.11)
      ..cubicTo(w * 0.46, h * 0.07, w * 0.44, h * 0.03, w * 0.42, 0)
      ..close();
    canvas.drawPath(topRight, Paint()..color = const Color(0xFFC4E8CC));

    final topLeft = Path()
      ..moveTo(-1, -1)
      ..lineTo(w * 0.30, -1)
      ..cubicTo(w * 0.26, h * 0.03, w * 0.16, h * 0.04, w * 0.08, h * 0.09)
      ..cubicTo(w * 0.03, h * 0.12, -1, h * 0.12, -1, h * 0.12)
      ..close();
    canvas.drawPath(topLeft, Paint()..color = const Color(0xFFD7EFDD));

    final midRight = Path()
      ..moveTo(w + 1, h * 0.10)
      ..cubicTo(w * 0.90, h * 0.22, w * 0.94, h * 0.36, w + 1, h * 0.43)
      ..close();
    canvas.drawPath(midRight, Paint()..color = const Color(0xFFDDF1E3));

    final bottom = Path()
      ..moveTo(-1, h * 0.955)
      ..cubicTo(w * 0.18, h * 0.91, w * 0.38, h * 0.985, w * 0.60, h * 0.955)
      ..cubicTo(w * 0.80, h * 0.925, w * 0.92, h * 0.94, w + 1, h * 0.955)
      ..lineTo(w + 1, h + 1)
      ..lineTo(-1, h + 1)
      ..close();
    canvas.drawPath(bottom, Paint()..color = const Color(0xFFDDF1E3));

    final innerBottom = Path()
      ..moveTo(-1, h * 0.985)
      ..cubicTo(w * 0.25, h * 0.955, w * 0.50, h * 1.005, w * 0.72, h * 0.985)
      ..cubicTo(w * 0.86, h * 0.972, w * 0.94, h * 0.975, w + 1, h * 0.985)
      ..lineTo(w + 1, h + 1)
      ..lineTo(-1, h + 1)
      ..close();
    canvas.drawPath(innerBottom, Paint()..color = const Color(0xFFEAF7EF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CornerWavePainter extends CustomPainter {
  const _CornerWavePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final back = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.24, h)
      ..cubicTo(w * 0.46, h * 0.74, w * 0.70, h * 0.94, w, h * 0.56)
      ..close();
    canvas.drawPath(back, Paint()..color = color.withValues(alpha: 0.55));

    final front = Path()
      ..moveTo(w, h)
      ..lineTo(w * 0.46, h)
      ..cubicTo(w * 0.62, h * 0.84, w * 0.82, h * 0.96, w, h * 0.72)
      ..close();
    canvas.drawPath(front, Paint()..color = color.withValues(alpha: 0.85));
  }

  @override
  bool shouldRepaint(covariant _CornerWavePainter oldDelegate) =>
      oldDelegate.color != color;
}
