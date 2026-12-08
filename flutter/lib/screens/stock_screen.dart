import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF2C3348);
const _muted = Color(0xFF656E80);
const _green = Color(0xFF2A7449);
const _greenDeep = Color(0xFF175E38);
const _pillBg = Color(0xFFE1F2E2);
const _thumbBg = Color(0xFFE3F2E4);
const _bg = Color(0xFFE9F5EC);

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
  List<String> _categories = [];
  String? _selectedCategory;
  final TextEditingController _search = TextEditingController();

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

  List<String> get _categoryOptions {
    final names = <String>{
      ..._categories,
      ..._products.map((p) => '${p['category_name'] ?? ''}'),
    };
    names.removeWhere((name) => name.trim().isEmpty);
    final list = names.toList()..sort();
    return list;
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final keyword = _search.text.trim().toLowerCase();
    return _products.where((product) {
      final name = '${product['name']}'.toLowerCase();
      final sku = '${product['sku']}'.toLowerCase();
      final matchKeyword =
          keyword.isEmpty || name.contains(keyword) || sku.contains(keyword);
      final category = '${product['category_name'] ?? ''}';
      final matchCategory =
          _selectedCategory == null || category == _selectedCategory;
      return matchKeyword && matchCategory;
    }).toList();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final api = ApiClient(widget.session);
      final json = await api.get('/api/products?limit=100');
      var categories = <String>[];
      try {
        final categoryJson = await api.get('/api/categories');
        categories = (categoryJson['data'] as List)
            .cast<Map<String, dynamic>>()
            .map((item) => '${item['name']}')
            .toList();
      } catch (_) {
        categories = <String>[];
      }
      if (!mounted) return;
      setState(() {
        _products = (json['data'] as List).cast<Map<String, dynamic>>();
        _categories = categories;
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
      body: Stack(
        children: [
          const Positioned.fill(child: CustomPaint(painter: _StockBgPainter())),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _header(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                  child: _searchRow(),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: _addStockButton(),
                ),
                const SizedBox(height: 12),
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
      children: [
        _backButton(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Kelola Stok',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _dark,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pantau dan atur stok produk dengan mudah',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: _muted,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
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
        child: Icon(Icons.arrow_back_rounded, color: _greenDeep, size: 26),
      ),
    );
  }

  Widget _searchRow() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: _dark.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const SizedBox(width: 12),
                const Icon(
                  Icons.search_rounded,
                  color: Color(0xFF7A8794),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: (_) => setState(() {}),
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 13, color: _dark),
                    decoration: const InputDecoration(
                      hintText: 'Cari produk...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: Color(0xFF8A94A3),
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 13),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        _filterButton(),
      ],
    );
  }

  Widget _filterButton() {
    final label = _selectedCategory ?? 'Semua Kategori';
    return PopupMenuButton<String>(
      tooltip: '',
      onSelected: (value) =>
          setState(() => _selectedCategory = value.isEmpty ? null : value),
      itemBuilder: (_) => [
        const PopupMenuItem(value: '', child: Text('Semua Kategori')),
        for (final name in _categoryOptions)
          PopupMenuItem(value: name, child: Text(name)),
      ],
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.filter_alt_outlined, size: 18, color: _dark),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 88),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _dark,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: _dark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _addStockButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: FilledButton.icon(
        onPressed: _pickProductForStock,
        style: FilledButton.styleFrom(
          backgroundColor: _green,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Tambah Stok',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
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
    final products = _filteredProducts;
    if (products.isEmpty) {
      return _emptyView();
    }
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        itemCount: products.length,
        itemBuilder: (_, index) => _item(products[index]),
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _thumb(imageUrl),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${product['name']}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: _dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${product['sku']} • Min. $minStock',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: low ? const Color(0xFFFDE7E7) : _pillBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 14,
                      color: low ? const Color(0xFFB91C1C) : _greenDeep,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      '$stock Stok',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: low ? const Color(0xFFB91C1C) : _greenDeep,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              _menuButton(product),
            ],
          ),
        ],
      ),
    );
  }

  Widget _thumb(String? imageUrl) {
    return Container(
      width: 80,
      height: 80,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: _thumbBg,
        borderRadius: BorderRadius.circular(17),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: imageUrl == null
            ? const Center(
                child: Icon(
                  Icons.inventory_2_outlined,
                  color: _green,
                  size: 28,
                ),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(
                    Icons.broken_image_outlined,
                    color: _green,
                    size: 28,
                  ),
                ),
              ),
      ),
    );
  }

  Widget _menuButton(Map<String, dynamic> product) {
    if (!_isAdmin) return const SizedBox.shrink();
    return PopupMenuButton<String>(
      tooltip: '',
      padding: EdgeInsets.zero,
      onSelected: (value) {
        if (value == 'edit') _editImage(product);
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('Edit Gambar')),
      ],
      child: const SizedBox(
        width: 32,
        height: 30,
        child: Icon(Icons.more_vert_rounded, size: 21, color: _dark),
      ),
    );
  }

  Future<void> _pickProductForStock() async {
    if (_products.isEmpty) {
      _showMessage('Belum ada produk');
      return;
    }
    final selected = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        minChildSize: 0.35,
        maxChildSize: 0.9,
        builder: (context, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Pilih Produk',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _dark,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: const Icon(Icons.close_rounded, size: 20),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                itemCount: _products.length,
                itemBuilder: (_, index) {
                  final product = _products[index];
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    title: Text(
                      '${product['name']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: _dark,
                      ),
                    ),
                    subtitle: Text(
                      '${product['sku']} • stok ${product['stock']}',
                      style: const TextStyle(fontSize: 12, color: _muted),
                    ),
                    onTap: () => Navigator.pop(sheetContext, product),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (selected != null) {
      await _updateStock(selected);
    }
  }

  Widget _emptyView() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.search_off_rounded, size: 44, color: _muted),
          const SizedBox(height: 10),
          Text(
            _products.isEmpty ? 'Belum ada produk' : 'Produk tidak ditemukan',
            style: const TextStyle(fontSize: 13, color: _muted),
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
          const Icon(Icons.wifi_off, size: 48, color: _muted),
          const SizedBox(height: 12),
          Text(
            _error ?? 'Gagal memuat data stok',
            style: const TextStyle(fontSize: 13, color: _muted),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _load,
            style: FilledButton.styleFrom(backgroundColor: _green),
            child: const Text('Coba Lagi'),
          ),
        ],
      ),
    );
  }
}

class _StockBgPainter extends CustomPainter {
  const _StockBgPainter();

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
          colors: [Color(0xFFF2F7F3), Color(0xFFF3F9F3), Color(0xFFF0F6F1)],
          stops: [0.0, 0.5, 1.0],
        ).createShader(rect),
    );

    _glow(
      canvas,
      size,
      const Offset(0.52, -0.01),
      0.50,
      0.11,
      const Color(0xFFE5EDE6),
    );

    final topBlob = Path()
      ..moveTo(w * 0.60, 0)
      ..cubicTo(w * 0.78, h * 0.005, w * 0.94, h * 0.03, w * 0.98, h * 0.08)
      ..cubicTo(w * 1.02, h * 0.13, w * 1.00, h * 0.18, w * 0.93, h * 0.20)
      ..cubicTo(w * 0.86, h * 0.22, w * 0.78, h * 0.16, w * 0.73, h * 0.10)
      ..cubicTo(w * 0.69, h * 0.06, w * 0.64, h * 0.02, w * 0.60, 0)
      ..close();
    canvas.drawPath(topBlob, Paint()..color = const Color(0xFFD9EBDD));

    _sprig(
      canvas,
      Offset(w * 0.80, h * 0.045),
      w * 0.055,
      const Color(0xFF8FC49B),
    );

    final wave = Path()
      ..moveTo(0, h * 0.945)
      ..cubicTo(w * 0.22, h * 0.905, w * 0.42, h * 0.975, w * 0.62, h * 0.955)
      ..cubicTo(w * 0.80, h * 0.935, w * 0.90, h * 0.925, w, h * 0.945)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFE3F0E5));

    final innerWave = Path()
      ..moveTo(0, h * 0.975)
      ..cubicTo(w * 0.25, h * 0.945, w * 0.50, h * 0.995, w * 0.72, h * 0.975)
      ..cubicTo(w * 0.86, h * 0.962, w * 0.94, h * 0.965, w, h * 0.975)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(innerWave, Paint()..color = const Color(0xFFEDF6EF));

    _sprig(
      canvas,
      Offset(w * 0.09, h * 0.945),
      w * 0.05,
      const Color(0xFFBCE0C6),
    );
    _sprig(
      canvas,
      Offset(w * 0.90, h * 0.955),
      w * 0.045,
      const Color(0xFFBCE0C6),
    );
  }

  void _glow(
    Canvas canvas,
    Size size,
    Offset center,
    double rx,
    double ry,
    Color color,
  ) {
    final c = Offset(center.dx * size.width, center.dy * size.height);
    final radius = size.width * rx;
    final yScale = (size.height * ry) / radius;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.scale(1.0, yScale);
    canvas.translate(-c.dx, -c.dy);
    canvas.drawRect(
      Rect.fromLTRB(-size.width, -size.height, 2 * size.width, 3 * size.height),
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: radius)),
    );
    canvas.restore();
  }

  void _sprig(Canvas canvas, Offset origin, double leafSize, Color color) {
    final paint = Paint()..color = color;

    void leaf(double dx, double dy, double angle, double scale) {
      canvas.save();
      canvas.translate(origin.dx + dx, origin.dy + dy);
      canvas.rotate(angle);
      final len = leafSize * scale;
      final path = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(len * 0.5, -len * 0.55, len, 0)
        ..quadraticBezierTo(len * 0.5, len * 0.55, 0, 0)
        ..close();
      canvas.drawPath(path, paint);
      canvas.restore();
    }

    leaf(0, 0, -0.95, 1.0);
    leaf(leafSize * 0.25, -leafSize * 0.20, -0.50, 0.85);
    leaf(leafSize * 0.55, -leafSize * 0.30, -0.05, 0.90);
    leaf(leafSize * 0.20, leafSize * 0.22, 0.55, 0.80);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
