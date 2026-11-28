import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/api_client.dart';
import '../../services/cart.dart';
import '../../services/payment_info.dart';
import '../../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);

const _paymentMethods = <String, String>{
  'transfer': 'Transfer Bank',
  'ewallet': 'E-Wallet',
  'cod': 'Bayar di Tempat (COD)',
};

String _formatRupiah(num value) {
  final digits = value.toStringAsFixed(0);
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
    buffer.write(digits[i]);
  }
  return 'Rp $buffer';
}

class _CheckoutData {
  const _CheckoutData({
    required this.address,
    required this.phone,
    required this.shippingCost,
    required this.paymentMethod,
    required this.note,
  });

  final String address;
  final String phone;
  final double shippingCost;
  final String paymentMethod;
  final String note;
}

class CartScreen extends StatefulWidget {
  const CartScreen({super.key, required this.session});

  final Session session;

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  bool _saving = false;

  String _rupiah(num value) => _formatRupiah(value);

  Future<void> _checkout() async {
    if (cart.isEmpty || _saving) return;

    final data = await showModalBottomSheet<_CheckoutData>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _CheckoutSheet(subtotal: cart.total),
    );
    if (data == null || !mounted) return;

    setState(() => _saving = true);
    try {
      final json = await ApiClient(widget.session).post('/api/orders', {
        'items': cart.items
            .map(
              (item) => {
                'product_id': item.productId,
                'quantity': item.quantity,
              },
            )
            .toList(),
        'payment_method': data.paymentMethod,
        'shipping_address': data.address,
        'phone': data.phone,
        'shipping_cost': data.shippingCost,
        if (data.note.isNotEmpty) 'note': data.note,
      });
      cart.clear();
      final orderId =
          ((json['data'] as Map<String, dynamic>)['id'] as num).toInt();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Pesanan Berhasil'),
          content: const Text(
            'Pesanan kamu sudah dibuat. Silakan cek menu Pesanan untuk melihat statusnya.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('OK'),
            ),
          ],
        ),
      );

      if (!mounted) return;
      if (data.paymentMethod != 'cod') {
        await _offerUploadProof(orderId, data.paymentMethod);
      }
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Gagal membuat pesanan');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _offerUploadProof(int orderId, String method) async {
    final info = await fetchPaymentInfo(widget.session);
    final instruction =
        info?.instructionFor(method) ??
        'Unggah bukti pembayaran agar pesanan segera diverifikasi admin.';

    if (!mounted) return;
    final shouldUpload = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Upload Bukti Bayar'),
        content: Text('$instruction\n\nUnggah bukti sekarang?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Nanti'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Upload'),
          ),
        ],
      ),
    );
    if (shouldUpload == true) {
      await _pickProof(orderId);
    }
  }

  Future<void> _pickProof(int orderId) async {
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null) return;

      final bytes = await file.readAsBytes();
      await ApiClient(widget.session).uploadBytes(
        '/api/orders/$orderId/payment',
        'image',
        bytes,
        file.name,
      );
      if (mounted) _showMessage('Bukti pembayaran berhasil diunggah');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (_) {
      if (mounted) _showMessage('Gagal mengunggah bukti pembayaran');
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
          'Keranjang',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: _bg,
        foregroundColor: _dark,
        elevation: 0,
      ),
      body: AnimatedBuilder(
        animation: cart,
        builder: (context, _) {
          if (cart.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.remove_shopping_cart_outlined,
                    size: 56,
                    color: Color(0xFF9CA3AF),
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Keranjang masih kosong',
                    style: TextStyle(color: Color(0xFF6B7280)),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  itemCount: cart.items.length,
                  itemBuilder: (_, index) => _cartItem(cart.items[index]),
                ),
              ),
              _checkoutBar(),
            ],
          );
        },
      ),
    );
  }

  Widget _cartItem(CartItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 52,
              height: 52,
              color: _bg,
              child: item.imageUrl == null
                  ? const Icon(Icons.inventory_2, color: _green)
                  : Image.network(
                      item.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          const Icon(Icons.broken_image_outlined, color: _green),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  _rupiah(item.price),
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    _qtyButton(
                      Icons.remove,
                      item.quantity > 1
                          ? () => cart.setQuantity(
                              item.productId,
                              item.quantity - 1,
                            )
                          : null,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        '${item.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    _qtyButton(
                      Icons.add,
                      item.quantity < item.stock
                          ? () => cart.setQuantity(
                              item.productId,
                              item.quantity + 1,
                            )
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              IconButton(
                onPressed: () => cart.remove(item.productId),
                icon: const Icon(Icons.close, size: 18, color: Colors.red),
                tooltip: 'Hapus',
              ),
              Text(
                _rupiah(item.subtotal),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  color: _dark,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _qtyButton(IconData icon, VoidCallback? onPressed) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: onPressed == null ? const Color(0xFF9CA3AF) : _green,
        ),
      ),
    );
  }

  Widget _checkoutBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Total',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                ),
              ),
              Text(
                _rupiah(cart.total),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                  color: _dark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: _saving ? null : _checkout,
            style: FilledButton.styleFrom(
              backgroundColor: _green,
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: _saving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Text('Buat Pesanan'),
          ),
        ],
      ),
    );
  }
}

class _CheckoutSheet extends StatefulWidget {
  const _CheckoutSheet({required this.subtotal});

  final double subtotal;

  @override
  State<_CheckoutSheet> createState() => _CheckoutSheetState();
}

class _CheckoutSheetState extends State<_CheckoutSheet> {
  final _formKey = GlobalKey<FormState>();
  final _address = TextEditingController();
  final _phone = TextEditingController();
  final _shippingCost = TextEditingController(text: '0');
  final _note = TextEditingController();
  String _paymentMethod = 'transfer';

  double get _shipping =>
      double.tryParse(_shippingCost.text.trim()) ?? 0;

  @override
  void dispose() {
    _address.dispose();
    _phone.dispose();
    _shippingCost.dispose();
    _note.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.pop(
      context,
      _CheckoutData(
        address: _address.text.trim(),
        phone: _phone.text.trim(),
        shippingCost: _shipping,
        paymentMethod: _paymentMethod,
        note: _note.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        16,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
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
              const Text(
                'Data Pengiriman',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _address,
                maxLines: 2,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Alamat pengiriman',
                  hintText: 'Jalan, nomor, kota',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.length < 5) return 'Alamat minimal 5 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9+\-\s]')),
                ],
                decoration: const InputDecoration(
                  labelText: 'Nomor HP',
                  hintText: '08xxxxxxxxxx',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.length < 8) return 'Nomor HP minimal 8 karakter';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _shippingCost,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Biaya kirim (Rp)',
                  prefixIcon: Icon(Icons.local_shipping_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _paymentMethod,
                decoration: const InputDecoration(
                  labelText: 'Metode pembayaran',
                  prefixIcon: Icon(Icons.payment_outlined),
                ),
                items: _paymentMethods.entries
                    .map(
                      (entry) => DropdownMenuItem(
                        value: entry.key,
                        child: Text(entry.value),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _paymentMethod = value);
                },
              ),
              const SizedBox(height: 8),
              Text(
                _paymentMethod == 'cod'
                    ? 'Pembayaran tunai saat pesanan diterima.'
                    : 'Instruksi tujuan bayar akan muncul setelah pesanan dibuat.',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Catatan (opsional)',
                  prefixIcon: Icon(Icons.notes_outlined),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _bg,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    _summaryRow('Subtotal barang', _formatRupiah(widget.subtotal)),
                    const SizedBox(height: 6),
                    _summaryRow('Biaya kirim', _formatRupiah(_shipping)),
                    const Divider(height: 20),
                    _summaryRow(
                      'Total',
                      _formatRupiah(widget.subtotal + _shipping),
                      bold: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _submit,
                style: FilledButton.styleFrom(
                  backgroundColor: _green,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Buat Pesanan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = TextStyle(
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      fontSize: bold ? 16 : 13,
      color: bold ? _dark : const Color(0xFF374151),
    );
    return Row(
      children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style),
      ],
    );
  }
}
