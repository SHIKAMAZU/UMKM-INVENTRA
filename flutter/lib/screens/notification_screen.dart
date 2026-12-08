import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'order_admin_screen.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _muted = Color(0xFF5B6B7C);

class NotificationScreen extends StatefulWidget {
  const NotificationScreen({super.key, required this.session});

  final Session session;

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _orders = [];
  int _orderTotal = 0;
  bool _allRead = false;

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
      final orders = await ApiClient(
        widget.session,
      ).get('/api/orders?status=pending&limit=20');
      if (!mounted) return;

      final meta = orders['meta'] as Map?;
      setState(() {
        _orders = (orders['data'] as List).cast<Map<String, dynamic>>();
        _orderTotal = (meta?['total'] as num?)?.toInt() ?? _orders.length;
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
        _error = 'Gagal memuat notifikasi';
        _loading = false;
      });
    }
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

  String _orderTime(Map<String, dynamic> order) {
    final date = DateTime.tryParse('${order['created_at']}')?.toLocal();
    if (date == null) return '-';
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(date.day)}/${two(date.month)} ${two(date.hour)}:${two(date.minute)}';
  }

  String? _imageUrl(Map<String, dynamic> order) {
    final url = '${order['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Future<void> _openOrders() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => OrderAdminScreen(session: widget.session),
      ),
    );
    if (mounted) _load();
  }

  void _markAllRead() {
    if (_allRead) return;
    setState(() => _allRead = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Semua notifikasi sudah dibaca')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFEFFCF5),
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _NotifBgPainter())),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.white, Colors.white],
                stops: [0.0, 0.10, 1.0],
              ).createShader(rect),
              child: Image.asset(
                'assets/images/notif_bottom.png',
                fit: BoxFit.fitWidth,
                alignment: Alignment.bottomCenter,
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 0),
                  child: _header(),
                ),
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: _sectionBar(),
                ),
                const SizedBox(height: 11),
                Expanded(child: _body()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: Row(
        children: [
          _backButton(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: const Text(
                    'Notifikasi',
                    style: TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: _dark,
                      height: 1.1,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: const Text(
                    'Informasi terbaru untuk Anda',
                    style: TextStyle(fontSize: 12, color: _muted, height: 1.2),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _backButton() {
    return InkWell(
      onTap: () => Navigator.maybePop(context),
      borderRadius: BorderRadius.circular(22),
      child: const SizedBox(
        width: 40,
        height: 40,
        child: Icon(Icons.arrow_back_rounded, color: _dark, size: 26),
      ),
    );
  }

  Widget _sectionBar() {
    final count = _allRead ? 0 : _orderTotal;
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 3, 5, 3),
          decoration: BoxDecoration(
            color: const Color(0xFFD7F2E2),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: _green.withValues(alpha: 0.10),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Pesanan Baru',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _dark,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: Color(0xFF45B381),
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '$count',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Material(
                color: const Color(0xFFD7F2E2),
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  onTap: _markAllRead,
                  borderRadius: BorderRadius.circular(22),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          size: 15,
                          color: Color(0xFF4C9B75),
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Tandai Semua Dibaca',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF5C8A76),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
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
      child: _orders.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 90, 20, 24),
              children: const [
                Icon(
                  Icons.notifications_off_outlined,
                  size: 48,
                  color: Color(0xFF9AA3AF),
                ),
                SizedBox(height: 12),
                Text(
                  'Tidak ada notifikasi',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(15, 0, 15, 26),
              itemCount: _orders.length,
              itemBuilder: (_, index) => _orderCard(_orders[index]),
            ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final url = _imageUrl(order);
    final product = '${order['product_name'] ?? ''}'.trim();
    final title = product.isEmpty ? 'Pesanan #${order['id']}' : product;
    final count = (order['item_count'] as num?)?.toInt() ?? 0;
    final qty = (order['total_quantity'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: _openOrders,
      child: Container(
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsets.fromLTRB(10, 10, 12, 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: 0.06),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Container(
                width: 38,
                height: 38,
                color: const Color(0xFFEAF9F0),
                child: url == null
                    ? const Icon(
                        Icons.shopping_bag_outlined,
                        color: _green,
                        size: 20,
                      )
                    : Image.network(
                        url,
                        width: 38,
                        height: 38,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.shopping_bag_outlined,
                          color: _green,
                          size: 20,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$title • ${order['user_name'] ?? '-'}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '$count jenis • $qty barang • ${_orderTime(order)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 9.8,
                      color: Color(0xFF7A8A87),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _rupiah((order['total'] as num?) ?? 0),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _green,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 10,
                        color: Color(0xFFE09A2E),
                      ),
                      SizedBox(width: 3),
                      Text(
                        'Menunggu',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFE09A2E),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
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
          Text(_error ?? 'Gagal memuat notifikasi'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _NotifBgPainter extends CustomPainter {
  const _NotifBgPainter();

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
          colors: [Color(0xFFE6F7EF), Color(0xFFF2FBF6), Color(0xFFEFFCF5)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    final topLeft = Path()
      ..moveTo(-1, -1)
      ..lineTo(w * 0.34, -1)
      ..cubicTo(w * 0.29, h * 0.02, w * 0.17, h * 0.02, w * 0.10, h * 0.065)
      ..cubicTo(w * 0.03, h * 0.11, -1, h * 0.12, -1, h * 0.12)
      ..close();
    canvas.drawPath(topLeft, Paint()..color = const Color(0xFFD8F2E1));
    _leaf(
      canvas,
      const Offset(-10, 30),
      -0.08,
      54,
      11,
      const Color(0xFFC6EBD3),
    );
    _leaf(canvas, const Offset(0, 15), 0.50, 40, 9, const Color(0xFFD5F0DE));

    final topRight = Path()
      ..moveTo(w * 0.61, -1)
      ..lineTo(w + 1, -1)
      ..lineTo(w + 1, h * 0.30)
      ..cubicTo(w * 0.92, h * 0.28, w * 0.85, h * 0.22, w * 0.78, h * 0.17)
      ..cubicTo(w * 0.70, h * 0.12, w * 0.63, h * 0.15, w * 0.57, h * 0.08)
      ..cubicTo(w * 0.54, h * 0.04, w * 0.58, h * 0.02, w * 0.61, -1)
      ..close();
    canvas.drawPath(topRight, Paint()..color = const Color(0xFFC9EBD5));

    final topRightInner = Path()
      ..moveTo(w * 0.70, h * 0.055)
      ..cubicTo(w * 0.80, h * 0.03, w * 0.92, h * 0.07, w + 1, h * 0.05)
      ..lineTo(w + 1, h * 0.20)
      ..cubicTo(w * 0.91, h * 0.23, w * 0.81, h * 0.19, w * 0.74, h * 0.16)
      ..cubicTo(w * 0.68, h * 0.13, w * 0.66, h * 0.085, w * 0.70, h * 0.055)
      ..close();
    canvas.drawPath(topRightInner, Paint()..color = const Color(0xFFDDF4E6));
  }

  void _leaf(
    Canvas canvas,
    Offset base,
    double angle,
    double length,
    double width,
    Color color,
  ) {
    canvas.save();
    canvas.translate(base.dx, base.dy);
    canvas.rotate(angle);
    final path = Path()
      ..moveTo(0, 0)
      ..cubicTo(length * 0.18, -width, length * 0.72, -width * 0.92, length, 0)
      ..cubicTo(length * 0.72, width * 0.92, length * 0.18, width, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawLine(
      Offset(length * 0.16, 0),
      Offset(length * 0.84, 0),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.28)
        ..strokeWidth = (width * 0.14).clamp(1.0, 2.6)
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
