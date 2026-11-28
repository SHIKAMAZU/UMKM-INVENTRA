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

  Future<void> _verifyPayment(
    BuildContext sheetContext,
    int orderId,
  ) async {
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
    final payStatus =
        _paymentStatusLabel(detail['payment_status'] as String?);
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
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF374151),
            ),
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
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text(
          'Pesanan Online',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: _bg,
        foregroundColor: _dark,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _errorView()
          : RefreshIndicator(
              onRefresh: _load,
              child: _orders.isEmpty
                  ? ListView(
                      padding: const EdgeInsets.all(20),
                      children: const [
                        SizedBox(height: 100),
                        Icon(Icons.receipt_long_outlined, size: 48),
                        SizedBox(height: 12),
                        Text(
                          'Belum ada pesanan masuk',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      itemCount: _orders.length,
                      itemBuilder: (_, index) => _orderCard(_orders[index]),
                    ),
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
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 48,
                height: 48,
                color: _bg,
                child: url == null
                    ? const Icon(Icons.receipt_long, color: _green)
                    : Image.network(
                        url,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.receipt_long, color: _green),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pesanan #${order['id']}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    '${order['user_name'] ?? '-'}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF6B7280),
                    ),
                  ),
                  Text(
                    '$count jenis • $qty barang • ${_rupiah((order['total'] as num?) ?? 0)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                  Text(
                    '${_paymentStatusLabel(order['payment_status'] as String?)}'
                    ' • ${_paymentMethodLabel(order['payment_method'] as String?)}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF9CA3AF),
                    ),
                  ),
                ],
              ),
            ),
            _statusPill(status),
          ],
        ),
      ),
    );
  }

  Widget _statusPill(String status) {
    final Color bg;
    final Color fg;
    switch (status) {
      case 'pending':
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFFB45309);
        break;
      case 'diproses':
        bg = const Color(0xFFE0F0FE);
        fg = const Color(0xFF1D6FD6);
        break;
      case 'selesai':
        bg = const Color(0xFFDDF4E8);
        fg = _green;
        break;
      default:
        bg = const Color(0xFFFEE2E2);
        fg = const Color(0xFFB91C1C);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        _statusLabel(status),
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: fg),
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
