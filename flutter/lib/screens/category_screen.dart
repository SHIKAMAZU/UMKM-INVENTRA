import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);
const _mint = Color(0xFFEDF8F2);
const _chipGreen = Color(0xFF0B6B4F);

class CategoryScreen extends StatefulWidget {
  const CategoryScreen({super.key, required this.session});

  final Session session;

  @override
  State<CategoryScreen> createState() => _CategoryScreenState();
}

class _CategoryScreenState extends State<CategoryScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _categories = [];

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
      final json = await ApiClient(widget.session).get('/api/categories');
      if (!mounted) return;
      setState(() {
        _categories = (json['data'] as List).cast<Map<String, dynamic>>();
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
        _error = 'Gagal memuat kategori';
        _loading = false;
      });
    }
  }

  Future<void> _form([Map<String, dynamic>? category]) async {
    final editing = category != null;
    final count = (category?['product_count'] as num?)?.toInt() ?? 0;
    final name = TextEditingController(text: '${category?['name'] ?? ''}');
    final description = TextEditingController(
      text: '${category?['description'] ?? ''}',
    );
    final image = TextEditingController(
      text: '${category?['image_url'] ?? ''}',
    );

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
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
                        Icons.category,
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
                            editing ? 'Edit Kategori' : 'Tambah Kategori',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: _dark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            editing
                                ? 'Perbarui nama atau deskripsi kategori'
                                : 'Buat kategori baru untuk produk',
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
                            count == 0
                                ? 'Belum ada produk di kategori ini'
                                : '$count produk terdaftar di kategori ini',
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
                  decoration: _fieldDecoration(
                    'Nama kategori',
                    Icons.label_outline,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: description,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _fieldDecoration(
                    'Deskripsi (opsional)',
                    Icons.notes,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: image,
                  keyboardType: TextInputType.url,
                  decoration: _fieldDecoration(
                    'Link gambar Cloudinary (opsional)',
                    Icons.cloud_outlined,
                    hint: 'https://res.cloudinary.com/.../kategori.jpg',
                    helper: 'Tempel URL gambar dari Cloudinary',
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
                          if (name.text.trim().isEmpty) {
                            _showMessage('Nama kategori wajib diisi');
                            return;
                          }
                          final text = description.text.trim();
                          final imageUrl = image.text.trim();
                          final body = {
                            'name': name.text.trim(),
                            'description': text.isEmpty ? null : text,
                            'image_url': imageUrl.isEmpty ? null : imageUrl,
                          };
                          try {
                            final api = ApiClient(widget.session);
                            if (editing) {
                              await api.put(
                                '/api/categories/${category['id']}',
                                body,
                              );
                            } else {
                              await api.post('/api/categories', body);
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
    description.dispose();
    image.dispose();

    if (saved == true) {
      _showMessage(editing ? 'Kategori diperbarui' : 'Kategori ditambahkan');
      await _load();
    }
  }

  InputDecoration _fieldDecoration(
    String label,
    IconData icon, {
    String? hint,
    String? helper,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      helperText: helper,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: _bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Future<void> _delete(Map<String, dynamic> category) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Kategori'),
        content: Text('Hapus ${category['name']}?'),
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

    if (sure != true) return;

    try {
      await ApiClient(
        widget.session,
      ).delete('/api/categories/${category['id']}');
      _showMessage('Kategori dihapus');
      await _load();
    } on ApiException catch (error) {
      _showMessage(error.message);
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
      backgroundColor: _mint,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: const _CategoryBgPainter()),
          ),
          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  child: _header(),
                ),
                const SizedBox(height: 24),
                Expanded(child: _content()),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _backButton(),
            const SizedBox(width: 6),
            const Expanded(
              child: Text(
                'Kategori',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: _dark,
                  height: 1.1,
                  shadows: [Shadow(color: Color(0xD9FFFFFF), blurRadius: 12)],
                ),
              ),
            ),
            if (_isAdmin) _addButton(),
          ],
        ),
        const SizedBox(height: 2),
        const Padding(
          padding: EdgeInsets.only(left: 46),
          child: Text(
            'Kelola kategori produk Anda dengan mudah',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF6B7280),
              height: 1.2,
              shadows: [Shadow(color: Color(0x99FFFFFF), blurRadius: 8)],
            ),
          ),
        ),
      ],
    );
  }

  Widget _backButton() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: () => Navigator.of(context).maybePop(),
        child: const SizedBox(
          width: 40,
          height: 40,
          child: Icon(Icons.arrow_back_rounded, color: _dark, size: 26),
        ),
      ),
    );
  }

  Widget _addButton() {
    return FilledButton.icon(
      onPressed: () => _form(),
      icon: const Icon(Icons.add_rounded, size: 16),
      label: const Text('Tambah Kategori'),
      style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFF097549),
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 36),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) return _errorView();
    return RefreshIndicator(
      onRefresh: _load,
      child: _categories.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              children: const [
                SizedBox(height: 80),
                Icon(
                  Icons.category_outlined,
                  size: 48,
                  color: Color(0xFF9AA3AF),
                ),
                SizedBox(height: 12),
                Text(
                  'Belum ada kategori',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: _categories.length,
              itemBuilder: (_, index) => _item(_categories[index]),
            ),
    );
  }

  String? _imageUrl(Map<String, dynamic> category) {
    final url = '${category['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Widget _thumb(String? imageUrl) {
    return Container(
      width: 76,
      height: 76,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF4E8),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(13),
        child: imageUrl == null
            ? Container(
                color: _bg,
                child: const Icon(Icons.category, color: _green, size: 26),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  color: _bg,
                  child: const Icon(Icons.broken_image_outlined, color: _green),
                ),
              ),
      ),
    );
  }

  Widget _countChip(int count) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFDDF4E8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.view_in_ar_outlined, size: 15, color: _chipGreen),
          const SizedBox(width: 4),
          Text(
            '$count produk',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _chipGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuButton(Map<String, dynamic> category) {
    return PopupMenuButton<String>(
      onSelected: (value) =>
          value == 'edit' ? _form(category) : _delete(category),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Edit')),
        PopupMenuItem(value: 'delete', child: Text('Hapus')),
      ],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: EdgeInsets.zero,
      offset: const Offset(0, 32),
      child: const SizedBox(
        width: 26,
        height: 30,
        child: Icon(
          Icons.more_vert_rounded,
          size: 20,
          color: Color(0xFF0B1B2B),
        ),
      ),
    );
  }

  Widget _item(Map<String, dynamic> category) {
    final count = (category['product_count'] as num?)?.toInt() ?? 0;
    final description = '${category['description'] ?? '-'}';
    final imageUrl = _imageUrl(category);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B5D4E).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            _thumb(imageUrl),
            const SizedBox(width: 12),
            Container(width: 1, height: 56, color: const Color(0xFFE6EEEA)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${category['name']}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: Color(0xFF0B1B2B),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF6B7280),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _countChip(count),
            if (_isAdmin) ...[const SizedBox(width: 2), _menuButton(category)],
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
          Text(_error ?? 'Gagal memuat kategori'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _load, child: const Text('Coba Lagi')),
        ],
      ),
    );
  }
}

Path _curveThrough(List<Offset> points) {
  final path = Path()..moveTo(points.first.dx, points.first.dy);
  for (var i = 0; i < points.length - 1; i++) {
    final p0 = i == 0 ? points[i] : points[i - 1];
    final p1 = points[i];
    final p2 = points[i + 1];
    final p3 = i + 2 < points.length ? points[i + 2] : points[i + 1];
    final c1 = Offset(p1.dx + (p2.dx - p0.dx) / 6, p1.dy + (p2.dy - p0.dy) / 6);
    final c2 = Offset(p2.dx - (p3.dx - p1.dx) / 6, p2.dy - (p3.dy - p1.dy) / 6);
    path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, p2.dx, p2.dy);
  }
  return path;
}

class _CategoryBgPainter extends CustomPainter {
  const _CategoryBgPainter();

  static const _topBlob = [
    Offset(0.672, 0.000),
    Offset(0.668, 0.007),
    Offset(0.654, 0.020),
    Offset(0.638, 0.040),
    Offset(0.618, 0.053),
    Offset(0.594, 0.066),
    Offset(0.580, 0.078),
    Offset(0.558, 0.100),
    Offset(0.462, 0.106),
    Offset(0.408, 0.132),
    Offset(0.360, 0.170),
    Offset(0.330, 0.215),
    Offset(0.315, 0.260),
  ];

  static const _darkWedge = [
    Offset(1.000, 0.060),
    Offset(0.960, 0.085),
    Offset(0.930, 0.115),
    Offset(0.910, 0.150),
    Offset(0.920, 0.190),
    Offset(0.960, 0.230),
    Offset(1.000, 0.245),
  ];

  static const _lightWave = [
    Offset(0.0000, 0.8988),
    Offset(0.0962, 0.8598),
    Offset(0.1923, 0.8479),
    Offset(0.2692, 0.8525),
    Offset(0.3462, 0.8677),
    Offset(0.4231, 0.8896),
    Offset(0.5000, 0.9120),
    Offset(0.5769, 0.9259),
    Offset(0.6538, 0.9292),
    Offset(0.7308, 0.9253),
    Offset(0.7692, 0.9074),
    Offset(0.8077, 0.8922),
    Offset(0.8462, 0.8677),
    Offset(0.8654, 0.8525),
    Offset(0.8846, 0.8347),
    Offset(0.9038, 0.8168),
    Offset(0.9231, 0.7989),
    Offset(0.9423, 0.7831),
    Offset(0.9615, 0.7685),
    Offset(0.9808, 0.7573),
    Offset(1.0000, 0.7500),
  ];

  static const _darkWave = [
    Offset(0.0000, 0.9220),
    Offset(0.1923, 0.8829),
    Offset(0.2692, 0.8849),
    Offset(0.3462, 0.9034),
    Offset(0.4231, 0.9220),
    Offset(0.5000, 0.9418),
    Offset(0.5769, 0.9583),
    Offset(0.6538, 0.9656),
    Offset(0.7308, 0.9650),
    Offset(0.7692, 0.9458),
    Offset(0.8077, 0.9301),
    Offset(0.8462, 0.9140),
    Offset(0.8654, 0.9067),
    Offset(0.8846, 0.9008),
    Offset(0.9038, 0.8948),
    Offset(0.9231, 0.8896),
    Offset(0.9423, 0.8862),
    Offset(0.9615, 0.8836),
    Offset(0.9808, 0.8823),
    Offset(1.0000, 0.8810),
  ];

  static List<Offset> _scaled(List<Offset> source, double w, double h) {
    return [for (final point in source) Offset(point.dx * w, point.dy * h)];
  }

  void _ellipseGradient(
    Canvas canvas,
    Size size,
    Offset center,
    double rx,
    double ry,
    List<Color> colors,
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
          colors: colors,
        ).createShader(Rect.fromCircle(center: c, radius: radius)),
    );
    canvas.restore();
  }

  void _leaf(
    Canvas canvas,
    Size size, {
    required Offset tip,
    required Offset base,
    required double width,
    double? widthB,
    required List<Color> colors,
    List<double>? stops,
    bool vein = false,
  }) {
    final t = Offset(tip.dx * size.width, tip.dy * size.height);
    final b = Offset(base.dx * size.width, base.dy * size.height);
    final mid = Offset((t.dx + b.dx) / 2, (t.dy + b.dy) / 2);
    final d = t - b;
    final len = d.distance;
    if (len <= 0) return;
    final perp = Offset(-d.dy, d.dx) / len;
    final c1 = mid + perp * width;
    final c2 = mid - perp * (widthB ?? width);
    final path = Path()
      ..moveTo(t.dx, t.dy)
      ..quadraticBezierTo(c1.dx, c1.dy, b.dx, b.dy)
      ..quadraticBezierTo(c2.dx, c2.dy, t.dx, t.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          colors: colors,
          stops: stops,
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ).createShader(path.getBounds()),
    );
    if (vein) {
      final v1 = Offset.lerp(b, t, 0.12)!;
      final v2 = Offset.lerp(b, t, 0.72)!;
      canvas.drawLine(
        v1,
        v2,
        Paint()
          ..color = const Color(0x88F2FBF6)
          ..strokeWidth = 1.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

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
          colors: [Color(0xFFDFF3E8), Color(0xFFE8F7EF), Color(0xFFEAF9F0)],
          stops: [0.0, 0.45, 1.0],
        ).createShader(rect),
    );

    _ellipseGradient(canvas, size, const Offset(0.60, 0.01), 0.30, 0.22, const [
      Color(0xFFECFAF3),
      Color(0x00ECFAF3),
    ]);

    final blob = _curveThrough(_scaled(_topBlob, w, h))
      ..lineTo(w, h * 0.300)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      blob,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFDEF4E8), Color(0xFFDEF4E8), Color(0x00DEF4E8)],
          stops: [0.0, 0.62, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h * 0.30))
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    final wedge = Path()
      ..moveTo(_darkWedge.first.dx * w, _darkWedge.first.dy * h);
    for (final point in _darkWedge.skip(1)) {
      wedge.lineTo(point.dx * w, point.dy * h);
    }
    wedge.close();
    canvas.drawPath(
      wedge,
      Paint()
        ..color = const Color(0xFFD2F0E0)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
    );

    final lightWave = _curveThrough(_scaled(_lightWave, w, h))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(
      lightWave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFD8F4E4), Color(0xFFDEF5E8), Color(0xFFD3F3E1)],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    final darkWave = _curveThrough(_scaled(_darkWave, w, h))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final darkRect = Rect.fromLTWH(0, h * 0.86, w, h * 0.14);
    canvas.drawPath(
      darkWave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC8EED9), Color(0xFFD4F5E1)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(darkRect),
    );

    _leaf(
      canvas,
      size,
      tip: const Offset(0.083, 0.762),
      base: const Offset(0.027, 0.866),
      width: 33,
      widthB: 26,
      colors: const [Color(0xFFDDF6E7), Color(0xFFD9F4E5), Color(0xFFC7EED7)],
      stops: const [0.0, 0.55, 1.0],
    );
    _leaf(
      canvas,
      size,
      tip: const Offset(0.184, 0.803),
      base: const Offset(0.028, 0.861),
      width: 19,
      colors: const [Color(0xFFD5F4E2), Color(0xFFC9EFDA), Color(0xFFBEEBD2)],
      stops: const [0.0, 0.50, 1.0],
      vein: true,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
