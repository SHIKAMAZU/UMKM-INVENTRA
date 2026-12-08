import 'package:flutter/material.dart';

import '../config/api_config.dart';
import '../services/api_client.dart';
import '../services/session.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);
const _mint = Color(0xFFEDF8F2);
const _chipGreen = Color(0xFF0B6B4F);
const _bodyText = Color(0xFF4B5563);
const _hint = Color(0xFF9AA3AF);

class SupplierScreen extends StatefulWidget {
  const SupplierScreen({super.key, required this.session});

  final Session session;

  @override
  State<SupplierScreen> createState() => _SupplierScreenState();
}

class _SupplierScreenState extends State<SupplierScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _suppliers = [];
  final _search = TextEditingController();
  String _query = '';

  bool get _isAdmin => widget.session.user?.role == 'admin';

  List<Map<String, dynamic>> get _filtered {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return _suppliers;
    return _suppliers.where((supplier) {
      final name = '${supplier['name'] ?? ''}'.toLowerCase();
      final phone = '${supplier['phone'] ?? ''}'.toLowerCase();
      final address = '${supplier['address'] ?? ''}'.toLowerCase();
      return name.contains(q) || phone.contains(q) || address.contains(q);
    }).toList();
  }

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
      final json = await ApiClient(widget.session).get('/api/suppliers');
      if (!mounted) return;
      setState(() {
        _suppliers = (json['data'] as List).cast<Map<String, dynamic>>();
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
        _error = 'Gagal memuat data supplier';
        _loading = false;
      });
    }
  }

  Future<void> _form([Map<String, dynamic>? supplier]) async {
    final editing = supplier != null;
    final name = TextEditingController(text: '${supplier?['name'] ?? ''}');
    final phone = TextEditingController(text: '${supplier?['phone'] ?? ''}');
    final email = TextEditingController(text: '${supplier?['email'] ?? ''}');
    final address = TextEditingController(
      text: '${supplier?['address'] ?? ''}',
    );
    final image = TextEditingController(
      text: '${supplier?['image_url'] ?? ''}',
    );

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
                        Icons.local_shipping,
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
                            editing ? 'Edit Supplier' : 'Tambah Supplier',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 18,
                              color: _dark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            editing
                                ? 'Perbarui data supplier'
                                : 'Lengkapi data supplier baru',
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
                const SizedBox(height: 20),
                TextField(
                  controller: name,
                  textCapitalization: TextCapitalization.words,
                  decoration: _fieldDecoration(
                    'Nama supplier',
                    Icons.storefront_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: phone,
                  keyboardType: TextInputType.phone,
                  decoration: _fieldDecoration('Telepon', Icons.phone_outlined),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _fieldDecoration('Email', Icons.mail_outline),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: address,
                  maxLines: 3,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _fieldDecoration(
                    'Alamat',
                    Icons.location_on_outlined,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: image,
                  keyboardType: TextInputType.url,
                  decoration: _fieldDecoration(
                    'Link gambar Cloudinary (opsional)',
                    Icons.cloud_outlined,
                    hint: 'https://res.cloudinary.com/.../supplier.jpg',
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
                            _showMessage('Nama supplier wajib diisi');
                            return;
                          }
                          String? optional(TextEditingController controller) {
                            final value = controller.text.trim();
                            return value.isEmpty ? null : value;
                          }

                          final body = {
                            'name': name.text.trim(),
                            'phone': optional(phone),
                            'email': optional(email),
                            'address': optional(address),
                            'image_url': optional(image),
                          };
                          try {
                            final api = ApiClient(widget.session);
                            if (editing) {
                              await api.put(
                                '/api/suppliers/${supplier['id']}',
                                body,
                              );
                            } else {
                              await api.post('/api/suppliers', body);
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
    phone.dispose();
    email.dispose();
    address.dispose();
    image.dispose();

    if (saved == true) {
      _showMessage(editing ? 'Supplier diperbarui' : 'Supplier ditambahkan');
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

  Future<void> _delete(Map<String, dynamic> supplier) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Supplier'),
        content: Text('Hapus ${supplier['name']}?'),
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
      ).delete('/api/suppliers/${supplier['id']}');
      _showMessage('Supplier dihapus');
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
            child: CustomPaint(painter: const _SupplierBgPainter()),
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
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _searchBar(),
                ),
                const SizedBox(height: 14),
                Expanded(child: _content()),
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
        const SizedBox(width: 4),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Data Supplier',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: _dark,
                  height: 1.1,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Kelola informasi supplier dengan mudah',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF6B7280),
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        if (_isAdmin) ...[const SizedBox(width: 8), _addButton()],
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
      label: const Text('Tambah Supplier'),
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

  Widget _searchBar() {
    return Container(
      height: 46,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(23),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B5D4E).withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          const SizedBox(width: 14),
          const Icon(Icons.search_rounded, size: 20, color: _hint),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _search,
              onChanged: (value) => setState(() => _query = value),
              style: const TextStyle(fontSize: 13, color: Color(0xFF334155)),
              decoration: const InputDecoration(
                isDense: true,
                hintText: 'Cari nama supplier...',
                hintStyle: TextStyle(fontSize: 13, color: _hint),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          _filterButton(),
          const SizedBox(width: 10),
        ],
      ),
    );
  }

  Widget _filterButton() {
    return InkWell(
      borderRadius: BorderRadius.circular(9),
      onTap: () {},
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: const Color(0xFFF2F4F3),
          borderRadius: BorderRadius.circular(9),
        ),
        child: const Icon(
          Icons.tune_rounded,
          size: 16,
          color: Color(0xFF6B7280),
        ),
      ),
    );
  }

  Widget _content() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) return _errorView();
    final items = _filtered;
    return RefreshIndicator(
      onRefresh: _load,
      child: items.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 24),
              children: [
                const SizedBox(height: 80),
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 48,
                  color: Color(0xFF9AA3AF),
                ),
                const SizedBox(height: 12),
                Text(
                  _query.trim().isEmpty
                      ? 'Belum ada data supplier'
                      : 'Supplier tidak ditemukan',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF6B7280)),
                ),
              ],
            )
          : ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              itemCount: items.length,
              itemBuilder: (_, index) => _item(items[index]),
            ),
    );
  }

  Widget _thumb(String? imageUrl) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 82,
        height: 82,
        child: imageUrl == null
            ? Container(
                color: _bg,
                child: const Icon(
                  Icons.local_shipping,
                  color: _green,
                  size: 30,
                ),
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

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: const Color(0xFF12A46B)),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: _bodyText, height: 1.2),
          ),
        ),
      ],
    );
  }

  Widget _statusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFD9F5E4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(
              color: Color(0xFF0E9F6E),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            'Aktif',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _chipGreen,
            ),
          ),
        ],
      ),
    );
  }

  Widget _menuButton(Map<String, dynamic> supplier) {
    return PopupMenuButton<String>(
      onSelected: (value) =>
          value == 'edit' ? _form(supplier) : _delete(supplier),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'edit', child: Text('Edit')),
        PopupMenuItem(value: 'delete', child: Text('Hapus')),
      ],
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      padding: EdgeInsets.zero,
      offset: const Offset(0, 34),
      child: Container(
        width: 30,
        height: 30,
        decoration: const BoxDecoration(
          color: Color(0xFFF3F5F6),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.more_vert_rounded,
          size: 18,
          color: Color(0xFF5B6470),
        ),
      ),
    );
  }

  String? _imageUrl(Map<String, dynamic> supplier) {
    final url = '${supplier['image_url'] ?? ''}'.trim();
    if (url.isEmpty) return null;
    return url.startsWith('http') ? url : '${ApiConfig.baseUrl}$url';
  }

  Widget _item(Map<String, dynamic> supplier) {
    final phone = '${supplier['phone'] ?? '-'}';
    final address = '${supplier['address'] ?? '-'}';
    final imageUrl = _imageUrl(supplier);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B5D4E).withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: const _CardWavePainter()),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  _thumb(imageUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${supplier['name']}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0B1B2B),
                            height: 1.1,
                          ),
                        ),
                        const SizedBox(height: 5),
                        _infoRow(Icons.call_rounded, phone),
                        const SizedBox(height: 3),
                        _infoRow(Icons.place_rounded, address),
                        const SizedBox(height: 6),
                        _statusChip(),
                      ],
                    ),
                  ),
                  if (_isAdmin) ...[
                    const SizedBox(width: 6),
                    Container(
                      width: 1,
                      height: 56,
                      color: const Color(0xFFE8EEF2),
                    ),
                    const SizedBox(width: 4),
                    _menuButton(supplier),
                  ],
                ],
              ),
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
          Text(_error ?? 'Gagal memuat data supplier'),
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

class _SupplierBgPainter extends CustomPainter {
  const _SupplierBgPainter();

  static const _topBlob = [
    Offset(0.635, 0.000),
    Offset(0.628, 0.030),
    Offset(0.604, 0.056),
    Offset(0.612, 0.079),
    Offset(0.625, 0.093),
    Offset(0.644, 0.106),
    Offset(0.731, 0.132),
    Offset(0.781, 0.139),
    Offset(0.815, 0.146),
    Offset(0.900, 0.150),
    Offset(1.000, 0.155),
  ];

  static const _lightWave = [
    Offset(0.0000, 0.7851),
    Offset(0.0385, 0.7884),
    Offset(0.0769, 0.7943),
    Offset(0.1154, 0.8029),
    Offset(0.1538, 0.8135),
    Offset(0.1923, 0.8261),
    Offset(0.2308, 0.8406),
    Offset(0.2692, 0.8571),
    Offset(0.3077, 0.8743),
    Offset(0.3462, 0.8909),
    Offset(0.3846, 0.9061),
    Offset(0.4231, 0.9200),
    Offset(0.4615, 0.9306),
    Offset(0.5000, 0.9405),
    Offset(0.5385, 0.9491),
    Offset(0.5769, 0.9570),
    Offset(0.6154, 0.9636),
    Offset(0.6538, 0.9689),
    Offset(0.6923, 0.9716),
    Offset(0.7308, 0.9716),
    Offset(0.7692, 0.9683),
    Offset(0.8077, 0.9623),
    Offset(0.8462, 0.9524),
    Offset(0.8846, 0.9405),
    Offset(0.9231, 0.9272),
    Offset(0.9615, 0.9147),
    Offset(1.0000, 0.9061),
  ];

  static const _darkWave = [
    Offset(0.0000, 0.8684),
    Offset(0.0385, 0.8604),
    Offset(0.0769, 0.8552),
    Offset(0.1154, 0.8532),
    Offset(0.1538, 0.8545),
    Offset(0.1923, 0.8585),
    Offset(0.2308, 0.8657),
    Offset(0.2692, 0.8757),
    Offset(0.3077, 0.8869),
    Offset(0.3462, 0.8981),
    Offset(0.3846, 0.9094),
    Offset(0.4231, 0.9233),
    Offset(0.4615, 0.9339),
    Offset(0.5000, 0.9438),
    Offset(0.5385, 0.9524),
    Offset(0.5769, 0.9603),
    Offset(0.6154, 0.9669),
    Offset(0.6538, 0.9722),
    Offset(0.6923, 0.9749),
    Offset(0.7308, 0.9749),
    Offset(0.7692, 0.9716),
    Offset(0.8077, 0.9656),
    Offset(0.8462, 0.9557),
    Offset(0.8846, 0.9438),
    Offset(0.9231, 0.9305),
    Offset(0.9615, 0.9180),
    Offset(1.0000, 0.9094),
  ];

  static List<Offset> _scaled(List<Offset> source, double w, double h) {
    return [for (final point in source) Offset(point.dx * w, point.dy * h)];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    canvas.drawRect(rect, Paint()..color = const Color(0xFFEDFAF2));

    final greenCenter = Offset(w * 0.10, -h * 0.03);
    final greenRadius = w * 0.38;
    canvas.save();
    canvas.translate(greenCenter.dx, greenCenter.dy);
    canvas.scale(1.0, (h * 0.12) / greenRadius);
    canvas.translate(-greenCenter.dx, -greenCenter.dy);
    canvas.drawRect(
      Rect.fromLTRB(-w, -h, 2 * w, 3 * h),
      Paint()
        ..shader =
            const RadialGradient(
              colors: [Color(0xFFE1F6EB), Color(0x00E1F6EB)],
            ).createShader(
              Rect.fromCircle(center: greenCenter, radius: greenRadius),
            ),
    );
    canvas.restore();

    final whiteCenter = Offset(w * 0.53, h * 0.02);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFFF3FAF7), Color(0x00F3FAF7)],
        ).createShader(Rect.fromCircle(center: whiteCenter, radius: w * 0.20)),
    );

    final topBlob = _curveThrough(_scaled(_topBlob, w, h))
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(topBlob, Paint()..color = const Color(0xFFD8F7E5));

    final lightWave = _curveThrough(_scaled(_lightWave, w, h))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lightWave, Paint()..color = const Color(0xFFDAF7E5));

    final darkWave = _curveThrough(_scaled(_darkWave, w, h))
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    final darkRect = Rect.fromLTWH(0, h * 0.85, w, h * 0.15);
    canvas.drawPath(
      darkWave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFC8F2DA), Color(0xFFDCF6E7)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(darkRect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _CardWavePainter extends CustomPainter {
  const _CardWavePainter();

  static const _cardWave = [
    Offset(0.720, 1.000),
    Offset(0.746, 0.931),
    Offset(0.777, 0.855),
    Offset(0.811, 0.779),
    Offset(0.871, 0.702),
    Offset(0.900, 0.700),
    Offset(0.923, 0.679),
    Offset(0.954, 0.603),
    Offset(0.985, 0.527),
    Offset(1.000, 0.490),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final wave =
        _curveThrough([
            for (final point in _cardWave) Offset(point.dx * w, point.dy * h),
          ])
          ..lineTo(w, h)
          ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0xFFDEF7E8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
