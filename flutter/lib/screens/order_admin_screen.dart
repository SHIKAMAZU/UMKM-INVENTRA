import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);

class OrderAdminScreen extends StatefulWidget {
  const OrderAdminScreen({super.key, required this.session});

  final Session session;

  @override
  State<OrderAdminScreen> createState() => _OrderAdminScreenState();
}

class _OrderAdminScreenState extends State<OrderAdminScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _orders = [];
  String _filter = 'semua';

  List<Map<String, dynamic>> get _visibleOrders {
    if (_filter == 'semua') return _orders;
    return _orders.where((order) => '${order['status']}' == _filter).toList();
  }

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
      final json = await ApiClient(widget.session).get('/api/orders?limit=100');
      if (!mounted) return;
      setState(() {
        _orders = (json['data'] as List).cast<Map<String, dynamic>>();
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
        _error = 'Gagal memuat pesanan';
        _loading = false;
      });
    }
  }

  String? _imageUrl(Map<String, dynamic> order) {
    final url = '${order['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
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

  String _statusLabel(String status) {
    switch (status) {
      case 'pending':
        return 'Menunggu';
      case 'diproses':
        return 'Diproses';
      case 'selesai':
        return 'Selesai';
      case 'dibatalkan':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  String _paymentMethodLabel(String? method) {
    switch (method) {
      case 'transfer':
        return 'Transfer Bank';
      case 'ewallet':
        return 'E-Wallet';
      case 'cod':
        return 'Bayar di Tempat (COD)';
      default:
        return '-';
    }
  }

  String _paymentStatusLabel(String? status) {
    switch (status) {
      case 'menunggu_verifikasi':
        return 'Menunggu Verifikasi';
      case 'lunas':
        return 'Lunas';
      default:
        return 'Belum Bayar';
    }
  }

  String? _proofUrl(Map<String, dynamic> detail) {
    final url = '${detail['payment_proof_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  void _openImage(String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.network(
              url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Padding(
                padding: EdgeInsets.all(24),
                child: Icon(Icons.broken_image_outlined, size: 48),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _verifyPayment(BuildContext sheetContext, int orderId) async {
    try {
      await ApiClient(
        widget.session,
      ).put('/api/orders/$orderId/payment/verify', {});
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (!mounted) return;
      _showMessage('Pembayaran berhasil diverifikasi');
      await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Widget _detailInfo(Map<String, dynamic> detail) {
    final method = _paymentMethodLabel(detail['payment_method'] as String?);
    final payStatus = _paymentStatusLabel(detail['payment_status'] as String?);
    final shipping = (detail['shipping_cost'] as num?) ?? 0;
    final address = '${detail['shipping_address'] ?? '-'}';
    final phone = '${detail['phone'] ?? '-'}';
    final proof = _proofUrl(detail);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _infoLine(Icons.payment_outlined, 'Pembayaran: $method'),
          const SizedBox(height: 4),
          _infoLine(Icons.verified_outlined, 'Status bayar: $payStatus'),
          const SizedBox(height: 4),
          _infoLine(
            Icons.local_shipping_outlined,
            'Ongkos kirim: ${_rupiah(shipping)}',
          ),
          const SizedBox(height: 4),
          _infoLine(Icons.location_on_outlined, address),
          const SizedBox(height: 4),
          _infoLine(Icons.phone_outlined, phone),
          if (proof != null) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: () => _openImage(proof),
              icon: const Icon(Icons.receipt_long_outlined, size: 18),
              label: const Text('Lihat bukti bayar'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoLine(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: const Color(0xFF6B7280)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 12, color: Color(0xFF374151)),
          ),
        ),
      ],
    );
  }

  Future<void> _openDetail(Map<String, dynamic> order) async {
    try {
      final json = await ApiClient(
        widget.session,
      ).get('/api/orders/${order['id']}');
      if (!mounted) return;
      final detail = json['data'] as Map<String, dynamic>;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (sheetContext) {
          final items = (detail['items'] as List).cast<Map<String, dynamic>>();
          final status = '${detail['status']}';
          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: const Color(0xFFD1E7DC),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Pesanan #${detail['id']}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF111827),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${detail['user_name'] ?? '-'} • ${_statusLabel(status)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _detailInfo(detail),
                  const SizedBox(height: 16),
                  for (final item in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item['product_name']} x${item['quantity']}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          Text(
                            _rupiah((item['subtotal'] as num?) ?? 0),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Total',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        _rupiah((detail['total'] as num?) ?? 0),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: _dark,
                        ),
                      ),
                    ],
                  ),
                  if ('${detail['payment_status']}' == 'menunggu_verifikasi' ||
                      ('${detail['payment_method']}' == 'cod' &&
                          '${detail['payment_status']}' != 'lunas')) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _verifyPayment(
                        sheetContext,
                        (detail['id'] as num).toInt(),
                      ),
                      style: FilledButton.styleFrom(backgroundColor: _green),
                      icon: const Icon(Icons.verified, size: 18),
                      label: Text(
                        '${detail['payment_method']}' == 'cod'
                            ? 'Tandai Lunas'
                            : 'Verifikasi Pembayaran',
                      ),
                    ),
                  ],
                  if (status == 'pending' || status == 'diproses') ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        if (status == 'pending')
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _updateStatus(
                                sheetContext,
                                (detail['id'] as num).toInt(),
                                'diproses',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: const Color(0xFF1D6FD6),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Proses'),
                            ),
                          )
                        else
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _updateStatus(
                                sheetContext,
                                (detail['id'] as num).toInt(),
                                'selesai',
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: _green,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              child: const Text('Selesaikan'),
                            ),
                          ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => _updateStatus(
                              sheetContext,
                              (detail['id'] as num).toInt(),
                              'dibatalkan',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: const Color(0xFFB91C1C),
                              side: const BorderSide(color: Color(0xFFFECACA)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text('Batalkan'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  Future<void> _updateStatus(
    BuildContext sheetContext,
    int orderId,
    String status,
  ) async {
    try {
      await ApiClient(
        widget.session,
      ).put('/api/orders/$orderId/status', {'status': status});
      if (sheetContext.mounted) Navigator.pop(sheetContext);
      if (!mounted) return;
      _showMessage('Status pesanan diperbarui');
      await _load();
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3FAF5),
      body: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(painter: _OrdersBgPainter()),
          ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 0, 0),
                  child: _header(),
                ),
                const SizedBox(height: 10),
                _filterChips(),
                const SizedBox(height: 14),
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
      height: 88,
      child: Stack(
        children: [
          Positioned(
            right: 0,
            top: 0,
            bottom: 0,
            width: 140,
            child: CustomPaint(painter: _LeavesPainter()),
          ),
          Positioned(
            left: 0,
            top: 0,
            bottom: 0,
            right: 122,
            child: Row(
              children: [
                _backButton(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          'Pesanan Online',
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
                          'Kelola pesanan dari pelanggan',
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF5B6B7C),
                            height: 1.2,
                          ),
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

  Widget _filterChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      child: Row(
        children: [
          _filterChip(
            'Semua',
            'semua',
            Icons.grid_view_rounded,
            _green,
            const Color(0xFFDFF3E6),
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Selesai',
            'selesai',
            Icons.check_circle_rounded,
            _green,
            const Color(0xFFDFF3E6),
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Dibatalkan',
            'dibatalkan',
            Icons.cancel_rounded,
            const Color(0xFFD14343),
            const Color(0xFFFDE2E2),
          ),
          const SizedBox(width: 8),
          _filterChip(
            'Diproses',
            'diproses',
            Icons.schedule_rounded,
            const Color(0xFF2F76D2),
            const Color(0xFFE3EDFB),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(
    String label,
    String value,
    IconData icon,
    Color accent,
    Color tint,
  ) {
    final active = _filter == value;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      decoration: BoxDecoration(
        color: active ? const Color(0xFF0B7A4B) : Colors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: active
            ? const []
            : [
                BoxShadow(
                  color: _dark.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(26),
          onTap: () => setState(() => _filter = value),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: active ? Colors.white : accent),
                const SizedBox(width: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: active ? Colors.white : accent,
                  ),
                ),
              ],
            ),
          ),
        ),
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
    final orders = _visibleOrders;
    return RefreshIndicator(
      onRefresh: _load,
      child: orders.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: const [
                SizedBox(height: 100),
                Icon(
                  Icons.receipt_long_outlined,
                  size: 48,
                  color: Color(0xFF9AA3AF),
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada pesanan masuk',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
              itemCount: orders.length,
              itemBuilder: (_, index) => _orderCard(orders[index]),
            ),
    );
  }

  Widget _orderCard(Map<String, dynamic> order) {
    final status = '${order['status']}';
    final url = _imageUrl(order);
    final count = (order['item_count'] as num?)?.toInt() ?? 0;
    final qty = (order['total_quantity'] as num?)?.toInt() ?? 0;

    return GestureDetector(
      onTap: () => _openDetail(order),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: 0.05),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Container(
                width: 74,
                height: 74,
                color: _bg,
                child: url == null
                    ? const Icon(
                        Icons.inventory_2_outlined,
                        color: _green,
                        size: 30,
                      )
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.inventory_2_outlined,
                          color: _green,
                          size: 30,
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Pesanan #${order['id']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                            color: Color(0xFF1F2937),
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      _statusPill(status),
                      const SizedBox(width: 2),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: Color(0xFF9AA3AF),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _metaLine(
                    Icons.person_rounded,
                    '${order['user_name'] ?? '-'}',
                  ),
                  const SizedBox(height: 4),
                  _metaLine(
                    Icons.inventory_2_rounded,
                    '$count jenis • $qty barang • ${_rupiah((order['total'] as num?) ?? 0)}',
                  ),
                  const SizedBox(height: 4),
                  _metaLine(
                    Icons.location_on_rounded,
                    '${_paymentStatusLabel(order['payment_status'] as String?)}'
                    ' • ${_paymentMethodLabel(order['payment_method'] as String?)}',
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metaLine(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 15, color: const Color(0xFF5B6B7C)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Color(0xFF5B6B7C)),
          ),
        ),
      ],
    );
  }

  Widget _statusPill(String status) {
    final Color bg;
    final Color fg;
    final IconData icon;
    switch (status) {
      case 'pending':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        icon = Icons.hourglass_top_rounded;
        break;
      case 'diproses':
        bg = const Color(0xFFE0F0FE);
        fg = const Color(0xFF1D6FD6);
        icon = Icons.schedule_rounded;
        break;
      case 'selesai':
        bg = const Color(0xFFDDF4E8);
        fg = _green;
        icon = Icons.check_circle_rounded;
        break;
      default:
        bg = const Color(0xFFFDE2E2);
        fg = const Color(0xFFD14343);
        icon = Icons.cancel_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            _statusLabel(status),
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: fg,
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
          Text(_error ?? 'Gagal memuat pesanan'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _OrdersBgPainter extends CustomPainter {
  const _OrdersBgPainter();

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
          colors: [Color(0xFFEAF7EE), Color(0xFFF4FAF6), Color(0xFFF8FCF9)],
          stops: [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    final topLeft = Path()
      ..moveTo(-1, -1)
      ..lineTo(w * 0.62, -1)
      ..cubicTo(w * 0.55, h * 0.06, w * 0.44, h * 0.04, w * 0.35, h * 0.10)
      ..cubicTo(w * 0.25, h * 0.17, w * 0.12, h * 0.16, -1, h * 0.23)
      ..close();
    canvas.drawPath(topLeft, Paint()..color = const Color(0xFFDCF2E3));

    final topLeftAccent = Path()
      ..moveTo(-1, -1)
      ..lineTo(w * 0.32, -1)
      ..cubicTo(w * 0.26, h * 0.05, w * 0.14, h * 0.06, w * 0.05, h * 0.12)
      ..cubicTo(-0.02, h * 0.15, -1, h * 0.14, -1, h * 0.14)
      ..close();
    canvas.drawPath(topLeftAccent, Paint()..color = const Color(0xFFCDEAD8));

    final topRight = Path()
      ..moveTo(w * 0.58, -1)
      ..lineTo(w + 1, -1)
      ..lineTo(w + 1, h * 0.25)
      ..cubicTo(w * 0.94, h * 0.24, w * 0.88, h * 0.18, w * 0.80, h * 0.15)
      ..cubicTo(w * 0.71, h * 0.11, w * 0.65, h * 0.14, w * 0.58, h * 0.08)
      ..close();
    canvas.drawPath(topRight, Paint()..color = const Color(0xFFE4F6EA));

    final rightGlow = Path()
      ..moveTo(w + 1, h * 0.10)
      ..cubicTo(w * 0.92, h * 0.22, w * 0.95, h * 0.36, w + 1, h * 0.43)
      ..close();
    canvas.drawPath(rightGlow, Paint()..color = const Color(0xFFEDF8F1));

    final bottom = Path()
      ..moveTo(-1, h * 0.945)
      ..cubicTo(w * 0.16, h * 0.90, w * 0.36, h * 0.98, w * 0.58, h * 0.95)
      ..cubicTo(w * 0.78, h * 0.92, w * 0.92, h * 0.935, w + 1, h * 0.95)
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

class _LeavesPainter extends CustomPainter {
  const _LeavesPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawOval(
      Rect.fromLTWH(w * 0.30, h * 0.86, w * 0.48, h * 0.12),
      Paint()..color = const Color(0xFFD2ECDC),
    );

    final stem = Path()
      ..moveTo(w * 0.60, h)
      ..quadraticBezierTo(w * 0.60, h * 0.58, w * 0.43, h * 0.10);
    canvas.drawPath(
      stem,
      Paint()
        ..color = const Color(0xFF4FB97D)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.022
        ..strokeCap = StrokeCap.round,
    );

    _leaf(
      canvas,
      Offset(w * 0.57, h * 0.80),
      -0.95,
      w * 0.30,
      h * 0.15,
      const Color(0xFF6FCE95),
    );
    _leaf(
      canvas,
      Offset(w * 0.55, h * 0.66),
      -1.85,
      w * 0.28,
      h * 0.14,
      const Color(0xFF4FBB7E),
    );
    _leaf(
      canvas,
      Offset(w * 0.51, h * 0.52),
      -0.85,
      w * 0.27,
      h * 0.14,
      const Color(0xFF7AD6A0),
    );
    _leaf(
      canvas,
      Offset(w * 0.47, h * 0.38),
      -1.80,
      w * 0.24,
      h * 0.13,
      const Color(0xFF5FC88A),
    );
    _leaf(
      canvas,
      Offset(w * 0.44, h * 0.25),
      -0.70,
      w * 0.22,
      h * 0.12,
      const Color(0xFF8BD9A9),
    );
    _leaf(
      canvas,
      Offset(w * 0.42, h * 0.13),
      -1.65,
      w * 0.20,
      h * 0.11,
      const Color(0xFF4FBB7E),
    );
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
      ..quadraticBezierTo(length * 0.45, -width, length, 0)
      ..quadraticBezierTo(length * 0.45, width, 0, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
