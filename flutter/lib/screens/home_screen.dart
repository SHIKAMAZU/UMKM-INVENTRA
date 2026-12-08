import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/session.dart';
import 'category_screen.dart';
import 'notification_screen.dart';
import 'order_admin_screen.dart';
import 'product_screen.dart';
import 'profile_screen.dart';
import 'report_screen.dart';
import 'stock_screen.dart';
import 'supplier_screen.dart';
import 'transaction_screen.dart';

const _dark = Color(0xFF0B5D4E);
const _green = Color(0xFF0E7A5F);
const _bg = Color(0xFFE6F7EF);
const _ink = Color(0xFF111827);
const _muted = Color(0xFF6B7280);
const _navActive = Color(0xFF00A060);
const _navInactive = Color(0xFF7C8698);

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.session});

  final Session session;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;
  bool _loading = true;
  String? _error;
  int _totalProducts = 0;
  int _todaySales = 0;
  int _lowCount = 0;
  int _pendingOrders = 0;
  List<Map<String, dynamic>> _lowStock = [];
  final ScrollController _menuController = ScrollController();
  double _menuProgress = 0;

  @override
  void initState() {
    super.initState();
    _menuController.addListener(_handleMenuScroll);
    _load(showLoading: true);
  }

  @override
  void dispose() {
    _menuController.removeListener(_handleMenuScroll);
    _menuController.dispose();
    super.dispose();
  }

  void _handleMenuScroll() {
    if (!_menuController.hasClients) return;
    final position = _menuController.position;
    final max = position.maxScrollExtent;
    final progress = max <= 0 ? 1.0 : (position.pixels / max).clamp(0.0, 1.0);
    if ((progress - _menuProgress).abs() > 0.002) {
      setState(() => _menuProgress = progress);
    }
  }

  Future<void> _load({bool showLoading = false}) async {
    if (showLoading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    try {
      final api = ApiClient(widget.session);
      final results = await Future.wait<Object>([
        api.get('/api/products?limit=1'),
        api.get('/api/products?low_stock=true&limit=5'),
        api.get('/api/orders?status=pending&limit=1'),
        _countTodaySales(api),
      ]);
      final all = results[0] as Map<String, dynamic>;
      final low = results[1] as Map<String, dynamic>;
      final pending = results[2] as Map<String, dynamic>;
      final today = results[3] as int;

      if (!mounted) return;
      setState(() {
        _totalProducts = _total(all);
        _lowCount = _total(low);
        _pendingOrders = _total(pending);
        _lowStock = (low['data'] as List).cast<Map<String, dynamic>>();
        _todaySales = today;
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
        _error = 'Gagal memuat data. Coba lagi.';
        _loading = false;
      });
    }
  }

  int _total(Map<String, dynamic> json) {
    final meta = json['meta'] as Map?;
    return (meta?['total'] as num?)?.toInt() ?? 0;
  }

  Future<void> _open(Widget screen) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) _load();
  }

  Future<int> _countTodaySales(ApiClient api) async {
    try {
      final json = await api.get('/api/sales?limit=100');
      final now = DateTime.now();
      return (json['data'] as List).where((item) {
        final date = DateTime.tryParse('${item['created_at']}')?.toLocal();
        return date != null &&
            date.year == now.year &&
            date.month == now.month &&
            date.day == now.day;
      }).length;
    } catch (_) {
      return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFF2FBF7), Color(0xFFEAF8F2)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: _tab == 2,
        body: _tab == 1
            ? ProductScreen(session: widget.session)
            : _tab == 2
            ? TransactionScreen(session: widget.session)
            : _tab == 3
            ? ProfileScreen(session: widget.session)
            : SafeArea(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? _errorView()
                    : Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 210,
                            child: IgnorePointer(
                              child: CustomPaint(
                                painter: const _HeaderWavePainter(),
                              ),
                            ),
                          ),
                          RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.all(20),
                              children: [
                                _header(),
                                const SizedBox(height: 20),
                                _welcomeBanner(),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    _statCard(
                                      icon: Icons.inventory_2,
                                      accent: const Color(0xFF00A155),
                                      circleBg: const Color(0xFFD9F6E8),
                                      waveLight: const Color(0xFFEAF9F2),
                                      waveStrong: const Color(0xFFCCF3E1),
                                      labelColor: const Color(0xFF5A6273),
                                      value: _totalProducts,
                                      label: 'Total Produk',
                                    ),
                                    const SizedBox(width: 10),
                                    _statCard(
                                      icon: Icons.warning_amber_rounded,
                                      accent: const Color(0xFFFE9E00),
                                      circleBg: const Color(0xFFFEEED0),
                                      waveLight: const Color(0xFFFEF3E3),
                                      waveStrong: const Color(0xFFFEEACA),
                                      labelColor: const Color(0xFF5D627D),
                                      value: _lowCount,
                                      label: 'Stok Menipis',
                                    ),
                                    const SizedBox(width: 10),
                                    _statCard(
                                      icon: Icons.calendar_month_rounded,
                                      accent: const Color(0xFF0088FD),
                                      circleBg: const Color(0xFFD6E9FE),
                                      waveLight: const Color(0xFFEEF5FE),
                                      waveStrong: const Color(0xFFD2E6FD),
                                      labelColor: const Color(0xFF4F73CD),
                                      value: _todaySales,
                                      label: 'Transaksi Hari Ini',
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 24),
                                Row(
                                  children: [
                                    Container(
                                      width: 5,
                                      height: 20,
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF04A869),
                                        borderRadius: BorderRadius.circular(3),
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    const Expanded(
                                      child: Text(
                                        'Menu Utama',
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0E2436),
                                        ),
                                      ),
                                    ),
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => _tab = 1),
                                      child: const Padding(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Lihat Semua',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF0B8A5B),
                                              ),
                                            ),
                                            SizedBox(width: 2),
                                            Icon(
                                              Icons.chevron_right_rounded,
                                              size: 20,
                                              color: Color(0xFF0B8A5B),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                _menuCarousel(),
                                const SizedBox(height: 14),
                                _menuIndicator(),
                                const SizedBox(height: 24),
                                _lowStockCard(),
                                const SizedBox(height: 16),
                                _promoBanner(),
                                const SizedBox(height: 12),
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
        bottomNavigationBar: _bottomNav(),
      ),
    );
  }

  Widget _bottomNav() {
    const items = [
      (icon: Icons.home, label: 'Home'),
      (icon: Icons.inventory_2_outlined, label: 'Produk'),
      (icon: Icons.receipt_long_outlined, label: 'Transaksi'),
      (icon: Icons.person_outline, label: 'Profil'),
    ];

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: _green.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: _dark.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _navItem(
                  index: i,
                  icon: items[i].icon,
                  label: items[i].label,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required String label,
  }) {
    final active = _tab == index;
    final color = active ? _navActive : _navInactive;
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        final returningHome = index == 0 && _tab != 0;
        setState(() => _tab = index);
        if (returningHome) _load();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: active ? 26 : 0,
              height: 3,
              decoration: BoxDecoration(
                color: _navActive,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        _storeIcon(),
        const SizedBox(width: 13),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'INVENTRA',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: _dark,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Sistem Manajemen\nStok Barang Toko',
                maxLines: 2,
                style: TextStyle(fontSize: 11, height: 1.25, color: _muted),
              ),
            ],
          ),
        ),
        _notificationAction(),
        const SizedBox(width: 10),
        _headerAction(
          icon: Icons.person_outline,
          onTap: () => setState(() => _tab = 3),
        ),
      ],
    );
  }

  Widget _storeIcon() {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF08784E).withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: const CustomPaint(painter: _StoreIconPainter()),
    );
  }

  Widget _notificationAction() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => NotificationScreen(session: widget.session),
                ),
              );
            },
            child: const Padding(
              padding: EdgeInsets.all(5),
              child: Icon(
                Icons.notifications_none_rounded,
                color: _dark,
                size: 27,
              ),
            ),
          ),
        ),
        if (_lowCount > 0 || _pendingOrders > 0)
          Positioned(
            top: 3,
            right: 4,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFF2FBF7), width: 1.4),
              ),
            ),
          ),
      ],
    );
  }

  Widget _headerAction({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.white,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Icon(icon, color: _dark, size: 22),
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${days[date.weekday - 1]}, ${date.day} '
        '${months[date.month - 1]} ${date.year}';
  }

  Widget _welcomeBanner() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width / (788 / 280);
        final radius = width * (34 / 788);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: _green.withValues(alpha: 0.20),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                const ColoredBox(color: Color(0xFF037350)),
                Image.asset(
                  'assets/images/welcome_banner.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Positioned(
                  left: width * (40 / 788),
                  top: height * (114 / 280),
                  child: Text(
                    'Kelola stok barang tokomu\ndengan mudah 👋',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: width * (30 / 788),
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                ),
                Positioned(
                  left: width * 0.043,
                  top: height * 0.735,
                  width: width * 0.305,
                  height: height * 0.190,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: width * 0.016),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3A8E79), Color(0xFF2C8670)],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                      borderRadius: BorderRadius.circular(height * 0.095),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_month_rounded,
                          color: Colors.white,
                          size: width * 0.028,
                        ),
                        SizedBox(width: width * 0.012),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              _formatDate(DateTime.now()),
                              maxLines: 1,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: width * 0.026,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.1,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color accent,
    required Color circleBg,
    required Color waveLight,
    required Color waveStrong,
    required Color labelColor,
    required int value,
    required String label,
  }) {
    return Expanded(
      child: AspectRatio(
        aspectRatio: 247 / 280,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final circle = h * 0.29;
            return Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(w * 0.115),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: 0.10),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _StatWavePainter(
                        light: waveLight,
                        strong: waveStrong,
                      ),
                    ),
                  ),
                  Positioned(
                    top: h * 0.055,
                    left: 0,
                    right: 0,
                    child: Center(
                      child: Container(
                        width: circle,
                        height: circle,
                        decoration: BoxDecoration(
                          color: circleBg,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, color: accent, size: circle * 0.58),
                      ),
                    ),
                  ),
                  Positioned(
                    top: h * 0.415,
                    left: 0,
                    right: 0,
                    child: Text(
                      '$value',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: h * 0.17,
                        fontWeight: FontWeight.w800,
                        color: const Color(0xFF0E2436),
                        height: 1.0,
                      ),
                    ),
                  ),
                  Positioned(
                    top: h * 0.61,
                    left: w * 0.06,
                    right: w * 0.06,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        label,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: h * 0.075,
                          fontWeight: FontWeight.w500,
                          color: labelColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _menuCarousel() {
    final menus =
        <
          ({
            IconData icon,
            String title,
            String description,
            VoidCallback onTap,
          })
        >[
          (
            icon: Icons.local_shipping,
            title: 'Data Supplier',
            description: 'Kelola data pemasok barang.',
            onTap: () => _open(SupplierScreen(session: widget.session)),
          ),
          (
            icon: Icons.sell,
            title: 'Kategori',
            description: 'Atur kategori produk.',
            onTap: () => _open(CategoryScreen(session: widget.session)),
          ),
          (
            icon: Icons.inventory_2,
            title: 'Kelola Stok',
            description: 'Pantau dan atur stok barang.',
            onTap: () => _open(StockScreen(session: widget.session)),
          ),
          (
            icon: Icons.bar_chart,
            title: 'Laporan',
            description: 'Lihat laporan penjualan dan stok.',
            onTap: () => _open(ReportScreen(session: widget.session)),
          ),
          (
            icon: Icons.shopping_cart,
            title: 'Pesanan Online',
            description: 'Kelola pesanan dari pelanggan online.',
            onTap: () => _open(OrderAdminScreen(session: widget.session)),
          ),
        ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth * 0.011;
        final cardWidth =
            (constraints.maxWidth - gap * (menus.length - 1)) / menus.length;
        final cardHeight = cardWidth * (282 / 156);
        return SizedBox(
          height: cardHeight + 8,
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              scrollbars: false,
              dragDevices: {
                PointerDeviceKind.touch,
                PointerDeviceKind.mouse,
                PointerDeviceKind.trackpad,
                PointerDeviceKind.stylus,
              },
            ),
            child: ListView.separated(
              controller: _menuController,
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 4),
              itemCount: menus.length,
              separatorBuilder: (_, _) => SizedBox(width: gap),
              itemBuilder: (context, index) {
                final menu = menus[index];
                return _menuCard(
                  icon: menu.icon,
                  title: menu.title,
                  description: menu.description,
                  width: cardWidth,
                  onTap: menu.onTap,
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _menuIndicator() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final trackWidth = constraints.maxWidth;
        final thumbWidth = trackWidth * 0.09;
        final left =
            (trackWidth - thumbWidth) *
            (0.30 + _menuProgress.clamp(0.0, 1.0) * 0.70);
        return SizedBox(
          height: 6,
          child: Stack(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: trackWidth,
                  height: 3,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F6F0),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              Positioned(
                left: left,
                top: 0.5,
                child: Container(
                  width: thumbWidth,
                  height: 5,
                  decoration: BoxDecoration(
                    color: const Color(0xFF069B5F),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _menuCard({
    required IconData icon,
    required String title,
    required String description,
    required double width,
    required VoidCallback onTap,
  }) {
    final w = width;
    final h = w * (282 / 156);
    final radius = w * 0.13;
    final circle = w * 0.58;
    final arrow = w * 0.29;
    return SizedBox(
      width: w,
      height: h,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFFFFF), Color(0xFFD6F4E6)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(radius),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0B8A5B).withValues(alpha: 0.08),
              blurRadius: w * 0.20,
              offset: Offset(0, w * 0.06),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(radius),
          child: InkWell(
            borderRadius: BorderRadius.circular(radius),
            onTap: onTap,
            child: Stack(
              children: [
                Positioned(
                  top: h * 0.025,
                  left: (w - circle) / 2,
                  child: Container(
                    width: circle,
                    height: circle,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE9F9F1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      color: const Color(0xFF00A060),
                      size: circle * 0.60,
                    ),
                  ),
                ),
                Positioned(
                  top: h * 0.36,
                  left: w * 0.055,
                  right: w * 0.055,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: w * 0.16,
                          fontWeight: FontWeight.w700,
                          height: 1.15,
                          color: const Color(0xFF0E2436),
                        ),
                      ),
                      SizedBox(height: h * 0.02),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: w * 0.098,
                          height: 1.18,
                          color: const Color(0xFF5A6273),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  bottom: h * 0.037,
                  left: (w - arrow) / 2,
                  child: Container(
                    width: arrow,
                    height: arrow,
                    decoration: const BoxDecoration(
                      color: Color(0xFFD4F5E4),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: const Color(0xFF009057),
                      size: arrow * 0.60,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _lowStockCard() {
    final safe = _lowCount == 0;
    final accent = safe ? _dark : Colors.orange;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Colors.white,
            safe ? _bg.withValues(alpha: 0.65) : const Color(0xFFFFF4E5),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: safe
              ? _green.withValues(alpha: 0.14)
              : Colors.orange.withValues(alpha: 0.22),
        ),
        boxShadow: [
          BoxShadow(
            color: _green.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: safe ? _bg : const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(
                    safe ? Icons.verified_user_outlined : Icons.shield_outlined,
                    color: accent,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        safe ? 'Stok Aman' : 'Perlu Perhatian',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: _ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        safe
                            ? 'Semua stok barang masih aman.'
                            : 'Ada $_lowCount barang yang stoknya hampir habis.',
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: _muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: safe ? _bg : const Color(0xFFFFE9D5),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    safe ? 'Aman' : 'Menipis',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: safe ? _dark : const Color(0xFFB45309),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (!safe) ...[
            const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
            for (final product in _lowStock) _lowStockItem(product),
          ],
        ],
      ),
    );
  }

  Widget _lowStockItem(Map<String, dynamic> product) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9))),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: _bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.inventory_2_outlined, color: _green),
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
                  'Stok: ${product['stock']}',
                  style: const TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Segera Restok',
              style: TextStyle(
                color: Color(0xFFB91C1C),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _promoBanner() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = width / (793 / 203);
        final radius = width * (34 / 793);
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: _green.withValues(alpha: 0.14),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/promo_banner.png',
                  fit: BoxFit.fill,
                  filterQuality: FilterQuality.high,
                ),
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: width * (45 / 793),
                    ),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kelola Bisnismu\nLebih Efisien',
                            style: TextStyle(
                              color: const Color(0xFF0B2D3A),
                              fontSize: width * (32 / 793),
                              fontWeight: FontWeight.w700,
                              height: 1.12,
                            ),
                          ),
                          SizedBox(height: width * (8 / 793)),
                          Text(
                            'Dengan INVENTRA, pencatatan stok\njadi lebih cepat dan mudah.',
                            style: TextStyle(
                              color: const Color(0xFF566E78),
                              fontSize: width * (20 / 793),
                              fontWeight: FontWeight.w400,
                              height: 1.15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.wifi_off, size: 48, color: Color(0xFF6B7280)),
            const SizedBox(height: 12),
            Text(_error ?? 'Gagal memuat data', textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => _load(showLoading: true),
              child: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatWavePainter extends CustomPainter {
  const _StatWavePainter({required this.light, required this.strong});

  final Color light;
  final Color strong;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final lightPath = Path()
      ..moveTo(0, h * 0.67)
      ..cubicTo(w * 0.14, h * 0.73, w * 0.28, h * 0.78, w * 0.48, h * 0.77)
      ..cubicTo(w * 0.68, h * 0.76, w * 0.84, h * 0.65, w, h * 0.59)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(lightPath, Paint()..color = light);

    final strongPath = Path()
      ..moveTo(0, h * 0.76)
      ..cubicTo(w * 0.14, h * 0.83, w * 0.30, h * 0.90, w * 0.50, h * 0.89)
      ..cubicTo(w * 0.70, h * 0.88, w * 0.85, h * 0.79, w, h * 0.69)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(strongPath, Paint()..color = strong);
  }

  @override
  bool shouldRepaint(covariant _StatWavePainter oldDelegate) =>
      oldDelegate.light != light || oldDelegate.strong != strong;
}

class _HeaderWavePainter extends CustomPainter {
  const _HeaderWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final area = math.min(w, 560.0);

    double cx(double fx) => (w - area) / 2 + fx * area;
    double rx(double fx) => w - (1 - fx) * area;
    double cy(double fy) => fy * area;

    final petal = Path()
      ..moveTo(cx(0.15), cy(-0.03))
      ..cubicTo(cx(0.17), cy(0.025), cx(0.23), cy(0.075), cx(0.31), cy(0.105))
      ..cubicTo(cx(0.39), cy(0.130), cx(0.50), cy(0.128), cx(0.56), cy(0.098))
      ..cubicTo(cx(0.62), cy(0.068), cx(0.615), cy(0.018), cx(0.60), cy(-0.03))
      ..close();
    canvas.drawPath(petal, Paint()..color = const Color(0xFFE4F6EE));

    final pale = Path()
      ..moveTo(rx(0.56), cy(0.11))
      ..cubicTo(rx(0.55), cy(0.06), rx(0.63), cy(0.03), rx(0.73), cy(0.03))
      ..cubicTo(rx(0.84), cy(0.02), rx(0.92), cy(0.00), rx(1.00), cy(0.02))
      ..lineTo(rx(1.00), cy(0.34))
      ..lineTo(rx(0.50), cy(0.34))
      ..cubicTo(rx(0.49), cy(0.23), rx(0.52), cy(0.15), rx(0.56), cy(0.11))
      ..close();
    canvas.drawPath(pale, Paint()..color = const Color(0xFFDBF3E8));

    final wave = Path()
      ..moveTo(rx(0.60), cy(-0.03))
      ..lineTo(rx(1.02), cy(-0.03))
      ..lineTo(rx(1.02), cy(0.078))
      ..cubicTo(
        rx(0.985),
        cy(0.072),
        rx(0.960),
        cy(0.060),
        rx(0.930),
        cy(0.052),
      )
      ..cubicTo(
        rx(0.915),
        cy(0.047),
        rx(0.905),
        cy(0.045),
        rx(0.895),
        cy(0.045),
      )
      ..cubicTo(
        rx(0.875),
        cy(0.047),
        rx(0.852),
        cy(0.054),
        rx(0.830),
        cy(0.064),
      )
      ..cubicTo(
        rx(0.795),
        cy(0.082),
        rx(0.755),
        cy(0.096),
        rx(0.718),
        cy(0.099),
      )
      ..cubicTo(
        rx(0.678),
        cy(0.101),
        rx(0.648),
        cy(0.064),
        rx(0.633),
        cy(0.038),
      )
      ..cubicTo(
        rx(0.620),
        cy(0.016),
        rx(0.610),
        cy(0.000),
        rx(0.600),
        cy(-0.030),
      )
      ..close();
    final waveRect = Rect.fromLTWH(
      rx(0.55),
      cy(-0.05),
      area * 0.47,
      area * 0.20,
    );
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF5EC99E), Color(0xFF2FB383), Color(0xFF0B9C66)],
          begin: Alignment.bottomLeft,
          end: Alignment.topRight,
        ).createShader(waveRect),
    );
  }

  @override
  bool shouldRepaint(covariant _HeaderWavePainter oldDelegate) => false;
}

class _StoreIconPainter extends CustomPainter {
  const _StoreIconPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    final squircle = _squirclePath(rect, 4.2);
    canvas.drawPath(
      squircle,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFF08A066), Color(0xFF067A4F)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    canvas.save();
    canvas.scale(w / 100, h / 100);

    final white = Paint()..color = Colors.white;

    final awning = Path()
      ..moveTo(30.5, 27)
      ..lineTo(72.5, 27)
      ..quadraticBezierTo(75.5, 27, 77, 31.5)
      ..lineTo(78, 44.5)
      ..arcToPoint(
        const Offset(64.5, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(51, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(37.5, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..arcToPoint(
        const Offset(24, 44.5),
        radius: const Radius.circular(6.75),
        clockwise: true,
      )
      ..lineTo(25, 31.5)
      ..quadraticBezierTo(26.5, 27, 30.5, 27)
      ..close();

    final slits = Path()
      ..addPath(_slit(40.5, 37), Offset.zero)
      ..addPath(_slit(51, 51), Offset.zero)
      ..addPath(_slit(61.5, 65), Offset.zero);

    final awningWithSlits = Path.combine(
      PathOperation.difference,
      awning,
      slits,
    );
    canvas.drawPath(awningWithSlits, white);

    final bodyPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final body = Path()
      ..moveTo(30.5, 51)
      ..lineTo(30.5, 73)
      ..quadraticBezierTo(30.5, 76.5, 34, 76.5)
      ..lineTo(68, 76.5)
      ..quadraticBezierTo(71.5, 76.5, 71.5, 73)
      ..lineTo(71.5, 51);
    canvas.drawPath(body, bodyPaint);

    final counter = Path()
      ..moveTo(32, 63.5)
      ..lineTo(59, 63.5);
    canvas.drawPath(counter, bodyPaint);

    canvas.restore();
  }

  Path _slit(double topCx, double bottomCx) {
    return Path()
      ..moveTo(topCx - 1.8, 34)
      ..lineTo(topCx + 1.8, 34)
      ..lineTo(bottomCx + 2.0, 47)
      ..quadraticBezierTo(bottomCx + 2.0, 48.5, bottomCx, 48.5)
      ..quadraticBezierTo(bottomCx - 2.0, 48.5, bottomCx - 2.0, 47)
      ..lineTo(topCx - 1.8, 34)
      ..close();
  }

  Path _squirclePath(Rect rect, double n) {
    final cx = rect.center.dx;
    final cy = rect.center.dy;
    final a = rect.width / 2;
    final b = rect.height / 2;
    final path = Path();
    const steps = 96;
    for (var i = 0; i <= steps; i++) {
      final t = 2 * math.pi * i / steps;
      final ct = math.cos(t);
      final st = math.sin(t);
      final px = cx + a * ct.sign * math.pow(ct.abs(), 2 / n).toDouble();
      final py = cy + b * st.sign * math.pow(st.abs(), 2 / n).toDouble();
      if (i == 0) {
        path.moveTo(px, py);
      } else {
        path.lineTo(px, py);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant _StoreIconPainter oldDelegate) => false;
}
