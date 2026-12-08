import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';
import 'product_detail_screen.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);

class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.session});

  final Session session;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  final _search = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategory;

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
      final json = await api.get('/api/products?limit=100');
      final categoryJson = await api.get('/api/categories');
      if (!mounted) return;
      setState(() {
        _products = (json['data'] as List).cast<Map<String, dynamic>>();
        _categories = (categoryJson['data'] as List)
            .cast<Map<String, dynamic>>();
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
        _error = 'Gagal memuat produk';
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filtered {
    final keyword = _search.text.trim().toLowerCase();
    return _products.where((product) {
      final name = '${product['name']}'.toLowerCase();
      final sku = '${product['sku']}'.toLowerCase();
      final matchesKeyword =
          keyword.isEmpty || name.contains(keyword) || sku.contains(keyword);
      final matchesCategory =
          _selectedCategory == null ||
          '${product['category_name'] ?? ''}'.trim() == _selectedCategory;
      return matchesKeyword && matchesCategory;
    }).toList();
  }

  List<String> get _categoryNames {
    final names = <String>[];
    for (final category in _categories) {
      final name = '${category['name'] ?? ''}'.trim();
      if (name.isNotEmpty && !names.contains(name)) names.add(name);
    }
    return names;
  }

  Future<bool> _form([
    Map<String, dynamic>? product,
    String? initialCategory,
  ]) async {
    final editing = product != null;
    final stockNow = (product?['stock'] as num?)?.toInt() ?? 0;
    final name = TextEditingController(text: '${product?['name'] ?? ''}');
    final sku = TextEditingController(text: '${product?['sku'] ?? ''}');
    final price = TextEditingController(text: '${product?['price'] ?? ''}');
    final stock = TextEditingController(text: '${product?['stock'] ?? 0}');
    final minStock = TextEditingController(
      text: '${product?['min_stock'] ?? 5}',
    );
    final category = TextEditingController(
      text: '${product?['category_name'] ?? initialCategory ?? ''}',
    );
    final pickedImage = ValueNotifier<XFile?>(null);
    final imagePicker = ImagePicker();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _bg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.inventory_2,
                        color: _green,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            editing ? 'Edit Produk' : 'Tambah Produk',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: _dark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            editing
                                ? 'Perbarui detail produk'
                                : 'Lengkapi detail produk baru',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (editing) ...[
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _bg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 20,
                          color: _green,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Stok saat ini $stockNow. Ubah lewat menu Kelola Stok.',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: _dark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: _fieldDecoration('Nama produk', null),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: sku,
                  textCapitalization: TextCapitalization.characters,
                  decoration: _fieldDecoration('SKU', Icons.qr_code_2),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(
                    'Harga',
                    Icons.payments_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: category,
                  textCapitalization: TextCapitalization.words,
                  decoration: _fieldDecoration(
                    'Kategori',
                    Icons.category_outlined,
                    hint: 'Pilih di bawah atau ketik baru',
                    helper: 'Kategori baru otomatis dibuat',
                  ),
                ),
                if (_categories.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final item in _categories)
                        ActionChip(
                          label: Text('${item['name']}'),
                          onPressed: () => category.text = '${item['name']}',
                          backgroundColor: _bg,
                          side: BorderSide.none,
                          labelStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _dark,
                          ),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      ValueListenableBuilder<XFile?>(
                        valueListenable: pickedImage,
                        builder: (context, file, _) {
                          final existing = editing ? _imageUrl(product) : null;
                          if (file != null) {
                            return const Icon(
                              Icons.check_circle,
                              color: _green,
                              size: 34,
                            );
                          }
                          if (existing != null) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.network(
                                existing,
                                width: 44,
                                height: 44,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.broken_image_outlined,
                                  color: _green,
                                  size: 30,
                                ),
                              ),
                            );
                          }
                          return const Icon(
                            Icons.image_outlined,
                            color: _green,
                            size: 34,
                          );
                        },
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ValueListenableBuilder<XFile?>(
                          valueListenable: pickedImage,
                          builder: (context, file, _) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                file == null
                                    ? 'Belum ada gambar dipilih'
                                    : file.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: _dark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final file = await imagePicker.pickImage(
                                      source: ImageSource.gallery,
                                      imageQuality: 85,
                                      maxWidth: 1200,
                                    );
                                    if (file != null) {
                                      pickedImage.value = file;
                                    }
                                  } catch (_) {
                                    _showMessage('Gagal memilih gambar');
                                  }
                                },
                                icon: const Icon(
                                  Icons.photo_library_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  file == null
                                      ? 'Pilih Gambar'
                                      : 'Ganti Gambar',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!editing) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: stock,
                    keyboardType: TextInputType.number,
                    decoration: _fieldDecoration(
                      'Stok awal',
                      Icons.add_box_outlined,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: minStock,
                  keyboardType: TextInputType.number,
                  decoration: _fieldDecoration(
                    'Stok minimal',
                    Icons.warning_amber_rounded,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _dark,
                          minimumSize: const Size.fromHeight(50),
                          side: const BorderSide(color: Color(0xFFD1E7DD)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        onPressed: () async {
                          if (name.text.trim().isEmpty ||
                              sku.text.trim().isEmpty) {
                            _showMessage('Nama dan SKU wajib diisi');
                            return;
                          }
                          final categoryName = category.text.trim();
                          if (categoryName.isEmpty) {
                            _showMessage('Kategori wajib diisi');
                            return;
                          }
                          try {
                            final api = ApiClient(widget.session);
                            var categoryId = _findCategoryId(categoryName);
                            if (categoryId == null) {
                              final created = await api.post(
                                '/api/categories',
                                {'name': categoryName},
                              );
                              final data =
                                  created['data'] as Map<String, dynamic>;
                              categoryId = (data['id'] as num).toInt();
                              _categories.add({...data, 'product_count': 0});
                            }
                            final body = <String, dynamic>{
                              'category_id': categoryId,
                              'sku': sku.text.trim(),
                              'name': name.text.trim(),
                              'price': int.tryParse(price.text) ?? 0,
                              'min_stock': int.tryParse(minStock.text) ?? 0,
                              if (!editing)
                                'stock': int.tryParse(stock.text) ?? 0,
                            };

                            int productId;
                            if (editing) {
                              productId = (product['id'] as num).toInt();
                              await api.put('/api/products/$productId', body);
                            } else {
                              final created = await api.post(
                                '/api/products',
                                body,
                              );
                              productId =
                                  ((created['data']
                                              as Map<String, dynamic>)['id']
                                          as num)
                                      .toInt();
                            }

                            final picked = pickedImage.value;
                            if (picked != null) {
                              final bytes = await picked.readAsBytes();
                              await api.uploadBytes(
                                '/api/products/$productId/image',
                                'image',
                                bytes,
                                picked.name,
                              );
                            }

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext, true);
                            }
                          } on ApiException catch (error) {
                            _showMessage(error.message);
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _green,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text('Simpan'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    name.dispose();
    sku.dispose();
    price.dispose();
    stock.dispose();
    minStock.dispose();
    category.dispose();
    pickedImage.dispose();

    if (saved == true) {
      _showMessage(editing ? 'Produk diperbarui' : 'Produk ditambahkan');
      await _load();
    }
    return saved == true;
  }

  InputDecoration _fieldDecoration(
    String label,
    IconData? icon, {
    String? hint,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      prefixIcon: icon == null ? null : Icon(icon),
      filled: true,
      fillColor: _bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  int? _findCategoryId(String name) {
    final target = name.trim().toLowerCase();
    for (final category in _categories) {
      if ('${category['name']}'.trim().toLowerCase() == target) {
        return (category['id'] as num).toInt();
      }
    }
    return null;
  }

  String? _imageUrl(Map<String, dynamic> product) {
    final url = '${product['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Future<bool> _delete(Map<String, dynamic> product) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Produk'),
        content: Text('Hapus ${product['name']}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (sure != true) return false;

    try {
      await ApiClient(widget.session).delete('/api/products/${product['id']}');
      _showMessage('Produk dihapus');
      await _load();
      return true;
    } on ApiException catch (error) {
      _showMessage(error.message);
      return false;
    }
  }

  Future<void> _openDetail(Map<String, dynamic> product) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProductDetailScreen(
          session: widget.session,
          product: product,
          onEdit: (item) => _form(item),
          onDelete: _delete,
        ),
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
      body: CustomPaint(
        painter: const _ProductBackgroundPainter(),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _header(),
              _searchBar(),
              if (_error == null) _categoryChips(),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _errorView()
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: _filtered.isEmpty ? _emptyView() : _productGrid(),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Row(
        children: [
          const Icon(Icons.shopping_bag_rounded, color: _green, size: 32),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Produk',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w800,
                color: Color(0xFF111827),
              ),
            ),
          ),
          if (_isAdmin)
            Tooltip(
              message: 'Tambah Produk',
              child: Material(
                color: _green,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => _form(),
                  child: const Padding(
                    padding: EdgeInsets.all(10),
                    child: Icon(Icons.add, color: Colors.white, size: 26),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: TextField(
          controller: _search,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            hintText: 'Cari nama atau SKU...',
            hintStyle: TextStyle(color: Color(0xFF9CA3AF)),
            prefixIcon: Icon(Icons.search, color: Color(0xFF6B7280)),
            filled: false,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
            contentPadding: EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ),
    );
  }

  Widget _categoryChips() {
    final names = _categoryNames;
    final chips = <Widget>[];
    for (var i = 0; i <= names.length; i++) {
      final label = i == 0 ? 'Semua' : names[i - 1];
      final selected = i == 0
          ? _selectedCategory == null
          : _selectedCategory == label;
      chips.add(
        GestureDetector(
          onTap: () => setState(() {
            _selectedCategory = i == 0 ? null : label;
          }),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
            decoration: BoxDecoration(
              color: selected ? _green : Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                if (!selected)
                  BoxShadow(
                    color: _dark.withValues(alpha: 0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? Colors.white : const Color(0xFF4B5563),
              ),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      height: 42,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: constraints.maxWidth),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < chips.length; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      chips[i],
                    ],
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _productGrid() {
    const padding = 20.0;
    const spacing = 14.0;
    final rows = <Widget>[];
    for (var i = 0; i < _filtered.length; i += 2) {
      final right = i + 1 < _filtered.length ? _filtered[i + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: spacing),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _item(_filtered[i])),
                const SizedBox(width: spacing),
                Expanded(
                  child: right == null ? const SizedBox.shrink() : _item(right),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(padding, 10, padding, 10),
      child: Column(children: rows),
    );
  }

  Widget _emptyView() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(20),
      children: const [
        SizedBox(height: 80),
        Icon(Icons.inventory_2_outlined, size: 48, color: Color(0xFF9CA3AF)),
        SizedBox(height: 12),
        Text(
          'Produk tidak ditemukan',
          textAlign: TextAlign.center,
          style: TextStyle(color: Color(0xFF6B7280)),
        ),
      ],
    );
  }

  Widget _item(Map<String, dynamic> product) {
    final stock = (product['stock'] as num).toInt();
    final minStock = (product['min_stock'] as num).toInt();
    final price = (product['price'] as num).toInt();
    final url = _imageUrl(product);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _openDetail(product),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 9, 9, 0),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: AspectRatio(
                        aspectRatio: 1.15,
                        child: Container(
                          color: _bg,
                          child: url == null
                              ? const Center(
                                  child: Icon(
                                    Icons.inventory_2_outlined,
                                    size: 40,
                                    color: _green,
                                  ),
                                )
                              : Image.network(
                                  url,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => const Center(
                                    child: Icon(
                                      Icons.broken_image_outlined,
                                      size: 36,
                                      color: _green,
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDDF4E8),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 12,
                              color: _green,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Stok $stock',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: _green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 6, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${product['name']}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                        color: Color(0xFF111827),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${product['sku']} • ${product['category_name'] ?? '-'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFF6B7280),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Rp $price',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: _green,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(
                          Icons.schedule,
                          size: 13,
                          color: Color(0xFF9CA3AF),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Min. $minStock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: Color(0xFF9CA3AF),
                            ),
                          ),
                        ),
                        if (_isAdmin) _productMenu(product),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _productMenu(Map<String, dynamic> product) {
    return PopupMenuButton<String>(
      tooltip: 'Menu produk',
      padding: EdgeInsets.zero,
      onSelected: (value) =>
          value == 'edit' ? _form(product) : _delete(product),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Edit')),
        PopupMenuItem(value: 'delete', child: Text('Hapus')),
      ],
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(color: _bg, shape: BoxShape.circle),
        child: const Icon(Icons.more_vert, size: 14, color: _green),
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
          Text(_error ?? 'Gagal memuat produk'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

class _ProductBackgroundPainter extends CustomPainter {
  const _ProductBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF7FDFA), Color(0xFFE9FAF2), Color(0xFFDCF4E9)],
          stops: [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    _glow(
      canvas,
      Offset(w * 0.08, 0),
      h * 0.62,
      _green.withValues(alpha: 0.13),
    );
    _glow(
      canvas,
      Offset(w, h * 0.12),
      h * 0.48,
      const Color(0xFF16A77C).withValues(alpha: 0.11),
    );
    _glow(
      canvas,
      Offset(w * -0.05, h * 0.92),
      h * 0.60,
      const Color(0xFF0E7A5F).withValues(alpha: 0.10),
    );
    _glow(
      canvas,
      Offset(w * 0.95, h * 0.88),
      h * 0.55,
      const Color(0xFF3CC78F).withValues(alpha: 0.12),
    );

    final blob = Path()
      ..moveTo(w * 0.70, h * 0.40)
      ..cubicTo(w * 0.86, h * 0.30, w * 1.04, h * 0.42, w * 0.99, h * 0.56)
      ..cubicTo(w * 0.95, h * 0.70, w * 0.78, h * 0.74, w * 0.69, h * 0.64)
      ..cubicTo(w * 0.61, h * 0.56, w * 0.62, h * 0.46, w * 0.70, h * 0.40)
      ..close();
    canvas.drawPath(
      blob,
      Paint()..color = const Color(0xFFBCEBD7).withValues(alpha: 0.26),
    );

    _ribbon(canvas, w, h, 0.30, 0.028);
    _ribbon(canvas, w, h, 0.58, 0.020, flip: true);

    final dotPaint = Paint()..color = _green.withValues(alpha: 0.035);
    const spacing = 24.0;
    for (double y = 12; y < h; y += spacing) {
      for (double x = 12; x < w; x += spacing) {
        canvas.drawCircle(Offset(x, y), 1.05, dotPaint);
      }
    }

    final sparklePaint = Paint()..color = _green.withValues(alpha: 0.14);
    _sparkle(canvas, Offset(w * 0.83, h * 0.20), 6, sparklePaint);
    _sparkle(canvas, Offset(w * 0.93, h * 0.27), 4, sparklePaint);
    _sparkle(canvas, Offset(w * 0.10, h * 0.30), 5, sparklePaint);
    _sparkle(canvas, Offset(w * 0.18, h * 0.36), 3, sparklePaint);
    _sparkle(canvas, Offset(w * 0.88, h * 0.66), 4, sparklePaint);

    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _green.withValues(alpha: 0.08);
    canvas.drawCircle(Offset(w * 0.92, h * 0.10), 46, arcPaint);
    canvas.drawCircle(Offset(w * 0.92, h * 0.10), 66, arcPaint);

    final topBack = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.27)
      ..cubicTo(w * 0.85, h * 0.31, w * 0.70, h * 0.21, w * 0.58, h * 0.16)
      ..cubicTo(w * 0.46, h * 0.11, w * 0.32, h * 0.15, w * 0.16, h * 0.10)
      ..cubicTo(w * 0.09, h * 0.08, w * 0.03, h * 0.04, 0, h * 0.06)
      ..close();
    canvas.drawPath(
      topBack,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFC9EFDF).withValues(alpha: 0.70),
            const Color(0xFFDCF6EB).withValues(alpha: 0.25),
          ],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.27)),
    );

    final topMid = Path()
      ..moveTo(w * 0.40, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.20)
      ..cubicTo(w * 0.87, h * 0.23, w * 0.75, h * 0.13, w * 0.65, h * 0.09)
      ..cubicTo(w * 0.56, h * 0.06, w * 0.48, h * 0.03, w * 0.40, 0)
      ..close();
    canvas.drawPath(
      topMid,
      Paint()..color = const Color(0xFFBFEBD9).withValues(alpha: 0.55),
    );

    final topAccent = Path()
      ..moveTo(w * 0.72, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.15)
      ..cubicTo(w * 0.91, h * 0.17, w * 0.85, h * 0.10, w * 0.80, h * 0.06)
      ..cubicTo(w * 0.77, h * 0.03, w * 0.75, h * 0.01, w * 0.72, 0)
      ..close();
    canvas.drawPath(
      topAccent,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            _green.withValues(alpha: 0.22),
            _green.withValues(alpha: 0.02),
          ],
        ).createShader(Rect.fromLTWH(w * 0.72, 0, w * 0.28, h * 0.15)),
    );

    final bottomBack = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 210)
      ..cubicTo(w * 0.17, h - 238, w * 0.39, h - 168, w * 0.63, h - 194)
      ..cubicTo(w * 0.79, h - 212, w * 0.92, h - 200, w, h - 188)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomBack,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFDDF5EA).withValues(alpha: 0.30),
            const Color(0xFFBFEBD9).withValues(alpha: 0.55),
          ],
        ).createShader(Rect.fromLTWH(0, h - 210, w, 210)),
    );

    final bottomFront = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 122)
      ..cubicTo(w * 0.22, h - 146, w * 0.46, h - 92, w * 0.70, h - 116)
      ..cubicTo(w * 0.84, h - 128, w * 0.94, h - 120, w, h - 110)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomFront,
      Paint()..color = const Color(0xFFCBEFDF).withValues(alpha: 0.60),
    );

    _waveStroke(canvas, w, h, -160, 0.07, 2.2);
    _waveStroke(canvas, w, h, -108, 0.045, 1.6);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _green.withValues(alpha: 0.10);
    canvas.drawCircle(Offset(w * 0.90, h * 0.34), 20, ring);
    canvas.drawCircle(Offset(w * 0.84, h * 0.40), 9, ring);
    canvas.drawCircle(Offset(w * 0.06, h * 0.48), 15, ring);

    final bubble = Paint()..color = _green.withValues(alpha: 0.07);
    canvas.drawCircle(Offset(w * 0.13, h * 0.18), 6, bubble);
    canvas.drawCircle(Offset(w * 0.21, h * 0.24), 3, bubble);
    canvas.drawCircle(Offset(w * 0.96, h * 0.58), 5, bubble);
  }

  void _glow(Canvas canvas, Offset center, double radius, Color color) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );
  }

  void _ribbon(
    Canvas canvas,
    double w,
    double h,
    double y,
    double opacity, {
    bool flip = false,
  }) {
    final sign = flip ? -1.0 : 1.0;
    final path = Path()
      ..moveTo(-w * 0.1, h * y)
      ..cubicTo(
        w * 0.28,
        h * y - 40 * sign,
        w * 0.62,
        h * y + 46 * sign,
        w * 1.1,
        h * y - 18 * sign,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.085
        ..color = _green.withValues(alpha: opacity),
    );
  }

  void _sparkle(Canvas canvas, Offset c, double s, Paint paint) {
    final path = Path()
      ..moveTo(c.dx, c.dy - s)
      ..quadraticBezierTo(c.dx + s * 0.16, c.dy - s * 0.16, c.dx + s, c.dy)
      ..quadraticBezierTo(c.dx + s * 0.16, c.dy + s * 0.16, c.dx, c.dy + s)
      ..quadraticBezierTo(c.dx - s * 0.16, c.dy + s * 0.16, c.dx - s, c.dy)
      ..quadraticBezierTo(c.dx - s * 0.16, c.dy - s * 0.16, c.dx, c.dy - s)
      ..close();
    canvas.drawPath(path, paint);
  }

  void _waveStroke(
    Canvas canvas,
    double w,
    double h,
    double offset,
    double opacity,
    double width,
  ) {
    final path = Path()
      ..moveTo(0, h + offset)
      ..cubicTo(
        w * 0.22,
        h + offset - 22,
        w * 0.44,
        h + offset + 22,
        w * 0.66,
        h + offset,
      )
      ..cubicTo(
        w * 0.82,
        h + offset - 16,
        w * 0.93,
        h + offset - 8,
        w,
        h + offset + 4,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..color = _green.withValues(alpha: opacity),
    );
  }

  @override
  bool shouldRepaint(covariant _ProductBackgroundPainter oldDelegate) => false;
}
