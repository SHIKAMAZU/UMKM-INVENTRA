import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);

class StockScreen extends StatefulWidget {
  const StockScreen({super.key, required this.session});

  final Session session;

  @override
  State<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends State<StockScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _products = [];

  bool get _isAdmin => widget.session.user?.role == 'admin';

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
      final json = await ApiClient(
        widget.session,
      ).get('/api/products?limit=100');
      if (!mounted) return;
      setState(() {
        _products = (json['data'] as List).cast<Map<String, dynamic>>();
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
        _error = 'Gagal memuat data stok';
        _loading = false;
      });
    }
  }

  Future<void> _updateStock(Map<String, dynamic> product) async {
    final qty = TextEditingController();
    final currentImage = '${product['image_url'] ?? ''}'.trim();
    final image = TextEditingController(text: currentImage);
    String type = 'in';

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(context).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Stok ${product['name']} (sekarang ${product['stock']})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  decoration: InputDecoration(
                    labelText: 'Jenis',
                    filled: true,
                    fillColor: _bg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'in', child: Text('Stok Masuk')),
                    DropdownMenuItem(value: 'out', child: Text('Stok Keluar')),
                    DropdownMenuItem(value: 'adjust', child: Text('Sesuaikan')),
                  ],
                  onChanged: (value) => setSheet(() => type = value ?? 'in'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: qty,
                  autofocus: true,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration('Jumlah'),
                ),
                if (_isAdmin) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: image,
                    keyboardType: TextInputType.url,
                    decoration: _fieldDecoration(
                      'Link gambar Cloudinary (opsional)',
                      hint: 'https://res.cloudinary.com/.../produk.jpg',
                      helper: 'Kosongkan untuk menghapus gambar',
                    ),
                  ),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: image,
                    builder: (context, value, _) {
                      final url = value.text.trim();
                      if (url.isEmpty || !url.startsWith('http')) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: Image.network(
                            url,
                            height: 140,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              height: 80,
                              color: _bg,
                              alignment: Alignment.center,
                              child: const Text(
                                'Gambar tidak dapat dimuat',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF6B7280),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: _green),
                  onPressed: () async {
                    final quantity = int.tryParse(qty.text) ?? 0;
                    if (quantity <= 0) {
                      _showMessage('Jumlah harus lebih dari 0');
                      return;
                    }

                    final imageUrl = image.text.trim();
                    if (_isAdmin &&
                        imageUrl.isNotEmpty &&
                        !imageUrl.startsWith('http')) {
                      _showMessage(
                        'Link gambar harus diawali http:// atau https://',
                      );
                      return;
                    }

                    try {
                      final api = ApiClient(widget.session);
                      await api.post('/api/products/${product['id']}/stock', {
                        'type': type,
                        'quantity': quantity,
                      });

                      if (_isAdmin && imageUrl != currentImage) {
                        await api.put('/api/products/${product['id']}', {
                          'image_url': imageUrl.isEmpty ? null : imageUrl,
                        });
                      }

                      if (context.mounted) Navigator.pop(context, true);
                    } on ApiException catch (error) {
                      _showMessage(error.message);
                    }
                  },
                  child: const Text('Simpan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    qty.dispose();
    image.dispose();
    if (saved == true) {
      _showMessage('Stok berhasil diperbarui');
      await _load();
    }
  }

  Future<void> _editImage(Map<String, dynamic> product) async {
    final image = TextEditingController(text: '${product['image_url'] ?? ''}');

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Gambar Produk'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: image,
                  keyboardType: TextInputType.url,
                  decoration: _fieldDecoration(
                    'Link gambar Cloudinary',
                    hint: 'https://res.cloudinary.com/.../produk.jpg',
                    helper: 'Kosongkan untuk menghapus gambar',
                  ),
                ),
                ValueListenableBuilder<TextEditingValue>(
                  valueListenable: image,
                  builder: (context, value, _) {
                    final url = value.text.trim();
                    if (url.isEmpty || !url.startsWith('http')) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Image.network(
                          url,
                          height: 140,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            height: 80,
                            color: _bg,
                            alignment: Alignment.center,
                            child: const Text(
                              'Gambar tidak dapat dimuat',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFF6B7280),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final url = image.text.trim();
              if (url.isNotEmpty && !url.startsWith('http')) {
                _showMessage('Link gambar harus diawali http:// atau https://');
                return;
              }
              try {
                await ApiClient(widget.session).put(
                  '/api/products/${product['id']}',
                  {'image_url': url.isEmpty ? null : url},
                );
                if (dialogContext.mounted) Navigator.pop(dialogContext, true);
              } on ApiException catch (error) {
                _showMessage(error.message);
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    image.dispose();
    if (saved == true) {
      _showMessage('Gambar produk diperbarui');
      await _load();
    }
  }

  InputDecoration _fieldDecoration(
    String label, {
    String? hint,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      filled: true,
      fillColor: _bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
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
        title: const Text('Kelola Stok'),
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
              child: ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: _products.length,
                itemBuilder: (_, index) => _item(_products[index]),
              ),
            ),
    );
  }

  String? _imageUrl(Map<String, dynamic> product) {
    final url = '${product['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Widget _item(Map<String, dynamic> product) {
    final stock = (product['stock'] as num).toInt();
    final minStock = (product['min_stock'] as num).toInt();
    final low = stock <= minStock;
    final imageUrl = _imageUrl(product);

    return Container(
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
              width: 44,
              height: 44,
              color: _bg,
              child: imageUrl == null
                  ? const Icon(Icons.layers, color: _green)
                  : Image.network(
                      imageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.broken_image_outlined,
                        color: _green,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${product['name']}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${product['sku']} • min $minStock',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: low ? const Color(0xFFFEE2E2) : const Color(0xFFDDF4E8),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$stock',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: low ? const Color(0xFFB91C1C) : _green,
              ),
            ),
          ),
          PopupMenuButton<String>(
            onSelected: (value) {
              if (value == 'stock') _updateStock(product);
              if (value == 'edit') _editImage(product);
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'stock', child: Text('Ubah Stok')),
              if (_isAdmin)
                const PopupMenuItem(value: 'edit', child: Text('Edit Gambar')),
            ],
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
          Text(_error ?? 'Gagal memuat data stok'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}
