import 'package:flutter/material.dart';

import '../services/session.dart';
import 'login_screen.dart';

const _green = Color(0xFF168B68);
const _dark = Color(0xFF086B50);
const _emerald = Color(0xFF16A77C);
const _mint = Color(0xFFDDF7ED);
const _bg = Color(0xFFF0FBF6);
const _ink = Color(0xFF174F40);
const _muted = Color(0xFF84968F);
const _divider = Color(0xFFE8F1ED);
const _danger = Color(0xFFEF4050);

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.session});

  final Session session;

  Future<void> _logout(BuildContext context) async {
    await session.clear();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => LoginScreen(session: session)),
      (route) => false,
    );
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _roleLabel(String? role) {
    if (role == null || role.isEmpty) return 'Admin';
    return role[0].toUpperCase() + role.substring(1);
  }

  String _updatedAt() {
    const months = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];
    final now = DateTime.now();
    return '${now.day} ${months[now.month - 1]} ${now.year} • '
        '${_two(now.hour)}:${_two(now.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final user = session.user;

    return Scaffold(
      backgroundColor: _bg,
      body: CustomPaint(
        painter: const _ProfileBackgroundPainter(),
        child: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _pageHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _profileCard(
                        user?.name,
                        user?.email,
                        user?.role,
                      ),
                      const SizedBox(height: 16),
                      _accountCard(user?.email, user?.name, user?.id),
                      const SizedBox(height: 16),
                      _systemCard(),
                      const SizedBox(height: 16),
                      _supportCard(context),
                      const SizedBox(height: 20),
                      _logoutButton(context),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pageHeader() {
    return const Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Profil',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              color: _dark,
              height: 1.1,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Kelola informasi akun dan aplikasi Anda',
            style: TextStyle(fontSize: 12, color: _muted),
          ),
        ],
      ),
    );
  }

  Widget _profileCard(String? name, String? email, String? role) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          constraints: const BoxConstraints(minHeight: 108),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_emerald, _dark],
            ),
          ),
          child: CustomPaint(
            painter: const _ProfileCardDecorationPainter(),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 14,
              ),
              child: Row(
                children: [
                  _avatar(),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          email ?? '-',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.white.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 8),
                        _roleBadge(role),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _avatar() {
    return SizedBox(
      width: 78,
      height: 78,
      child: Stack(
        children: [
          Container(
            width: 78,
            height: 78,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.22),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: _mint,
              ),
              child: const Icon(Icons.person, size: 38, color: _dark),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: _dark,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: const Icon(Icons.edit, size: 13, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleBadge(String? role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.shield_outlined, size: 12, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            _roleLabel(role),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountCard(String? email, String? name, int? id) {
    return _card(
      child: Column(
        children: [
          _cardHeader(
            icon: Icons.person_outline,
            title: 'Informasi Akun',
            subtitle: 'Data akun Anda saat ini',
          ),
          const SizedBox(height: 10),
          _accountRow(Icons.mail_outline, 'Email', email ?? '-'),
          _rowDivider(),
          _accountRow(Icons.person_outline, 'Nama', name ?? '-'),
          _rowDivider(),
          _accountRow(
            Icons.tag,
            'ID Pengguna',
            id?.toString() ?? '-',
          ),
        ],
      ),
    );
  }

  Widget _accountRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          _iconBox(icon),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 11, color: _muted),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: _ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _systemCard() {
    return _card(
      child: Column(
        children: [
          Row(
            children: [
              _iconBox(Icons.storefront_outlined),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Informasi Sistem',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tentang aplikasi INVENTRA',
                      style: TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const SizedBox(
                width: 76,
                height: 66,
                child: CustomPaint(painter: _StoreIllustrationPainter()),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(height: 1, color: _divider),
          const SizedBox(height: 4),
          _systemRow(
            icon: Icons.layers_outlined,
            label: 'Versi Aplikasi',
            value: const Text(
              'v1.0.0',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: _ink,
              ),
            ),
          ),
          _systemRow(
            icon: Icons.verified_user_outlined,
            label: 'Status Sistem',
            value: _activeBadge(),
          ),
          _systemRow(
            icon: Icons.calendar_today_outlined,
            label: 'Terakhir Diperbarui',
            value: Text(
              _updatedAt(),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _systemRow({
    required IconData icon,
    required String label,
    required Widget value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Icon(icon, size: 20, color: _green),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: _muted),
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            flex: 4,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: value,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activeBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: _mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: _emerald,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          const Text(
            'Aktif',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: _green,
            ),
          ),
        ],
      ),
    );
  }

  Widget _supportCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _mint.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: _mint),
      ),
      child: Row(
        children: [
          const Icon(Icons.lightbulb_outline, size: 25, color: _green),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Butuh Bantuan?',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: _dark,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Hubungi tim support kami jika mengalami kendala.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9.5, color: _muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _supportButton(context),
        ],
      ),
    );
  }

  Widget _supportButton(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _showSupport(context),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: _mint),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.headset_mic_outlined, size: 14, color: _dark),
              SizedBox(width: 4),
              Text(
                'Hubungi Kami',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _dark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _logoutButton(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFFFF6B78), _danger],
        ),
        boxShadow: [
          BoxShadow(
            color: _danger.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => _confirmLogout(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.logout, size: 18, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Keluar',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _dark.withValues(alpha: 0.05),
            blurRadius: 18,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _cardHeader({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Row(
      children: [
        _iconBox(icon),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: _muted),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _iconBox(IconData icon) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: _mint,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, size: 21, color: _green),
    );
  }

  Widget _rowDivider() {
    return const Divider(height: 1, indent: 56, color: _divider);
  }

  void _showSupport(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hubungi Kami'),
        content: const Text(
          'Tim support INVENTRA siap membantu Anda.\n\n'
          'Email: support@inventra.id\n'
          'Telepon: 0812-3456-7890',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _confirmLogout(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari aplikasi?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _logout(context);
            },
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }
}

class _ProfileBackgroundPainter extends CustomPainter {
  const _ProfileBackgroundPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_bg, Color(0xFFE9F8F1)],
        ).createShader(Offset.zero & size),
    );

    final topWave = Path()
      ..moveTo(w * 0.54, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.24)
      ..cubicTo(w * 0.86, h * 0.28, w * 0.74, h * 0.16, w * 0.64, h * 0.12)
      ..cubicTo(w * 0.58, h * 0.09, w * 0.56, h * 0.04, w * 0.54, 0)
      ..close();
    canvas.drawPath(
      topWave,
      Paint()..color = _mint.withValues(alpha: 0.55),
    );

    final topWave2 = Path()
      ..moveTo(w * 0.70, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h * 0.12)
      ..cubicTo(w * 0.90, h * 0.15, w * 0.82, h * 0.09, w * 0.76, h * 0.06)
      ..cubicTo(w * 0.73, h * 0.04, w * 0.72, h * 0.02, w * 0.70, 0)
      ..close();
    canvas.drawPath(
      topWave2,
      Paint()..color = _emerald.withValues(alpha: 0.06),
    );

    final bottomWave = Path()
      ..moveTo(0, h)
      ..lineTo(0, h - 150)
      ..cubicTo(w * 0.20, h - 172, w * 0.42, h - 118, w * 0.68, h - 142)
      ..cubicTo(w * 0.82, h - 154, w * 0.94, h - 146, w, h - 138)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(
      bottomWave,
      Paint()..color = _mint.withValues(alpha: 0.30),
    );

    final bottomLine = Path()
      ..moveTo(0, h - 96)
      ..cubicTo(w * 0.22, h - 116, w * 0.44, h - 66, w * 0.70, h - 88)
      ..cubicTo(w * 0.84, h - 100, w * 0.95, h - 92, w, h - 84);
    canvas.drawPath(
      bottomLine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = _green.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant _ProfileBackgroundPainter oldDelegate) => false;
}

class _ProfileCardDecorationPainter extends CustomPainter {
  const _ProfileCardDecorationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawCircle(
      Offset(w * 0.94, h * 0.10),
      h * 0.60,
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );

    final wave = Path()
      ..moveTo(0, h * 0.70)
      ..cubicTo(w * 0.25, h * 0.60, w * 0.55, h * 0.92, w, h * 0.66)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(wave, Paint()..color = Colors.white.withValues(alpha: 0.06));

    _cube(canvas, Offset(w * 0.90, h * 0.40), h * 0.26);

    canvas.drawRect(
      Rect.fromLTWH(w * 0.72, h * 0.64, w * 0.035, w * 0.035),
      Paint()..color = Colors.white.withValues(alpha: 0.12),
    );
    canvas.drawRect(
      Rect.fromLTWH(w * 0.65, h * 0.20, w * 0.024, w * 0.024),
      Paint()..color = Colors.white.withValues(alpha: 0.10),
    );
  }

  void _cube(Canvas canvas, Offset c, double s) {
    final top = Path()
      ..moveTo(c.dx, c.dy - s)
      ..lineTo(c.dx + s * 0.9, c.dy - s * 0.5)
      ..lineTo(c.dx, c.dy)
      ..lineTo(c.dx - s * 0.9, c.dy - s * 0.5)
      ..close();
    canvas.drawPath(top, Paint()..color = Colors.white.withValues(alpha: 0.16));

    final right = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx + s * 0.9, c.dy - s * 0.5)
      ..lineTo(c.dx + s * 0.9, c.dy + s * 0.5)
      ..lineTo(c.dx, c.dy + s)
      ..close();
    canvas.drawPath(
      right,
      Paint()..color = Colors.white.withValues(alpha: 0.09),
    );

    final left = Path()
      ..moveTo(c.dx, c.dy)
      ..lineTo(c.dx - s * 0.9, c.dy - s * 0.5)
      ..lineTo(c.dx - s * 0.9, c.dy + s * 0.5)
      ..lineTo(c.dx, c.dy + s)
      ..close();
    canvas.drawPath(
      left,
      Paint()..color = Colors.white.withValues(alpha: 0.06),
    );
  }

  @override
  bool shouldRepaint(covariant _ProfileCardDecorationPainter oldDelegate) =>
      false;
}

class _StoreIllustrationPainter extends CustomPainter {
  const _StoreIllustrationPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()..isAntiAlias = true;

    paint.color = _mint.withValues(alpha: 0.85);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.04, h * 0.80, w * 0.92, h * 0.16),
      paint,
    );

    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.18, h * 0.38, w * 0.64, h * 0.46),
      Radius.circular(w * 0.05),
    );
    paint.color = Colors.white;
    canvas.drawRRect(body, paint);
    paint
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = _emerald.withValues(alpha: 0.45);
    canvas.drawRRect(body, paint);
    paint.style = PaintingStyle.fill;

    final awning = Rect.fromLTWH(w * 0.12, h * 0.31, w * 0.76, h * 0.16);
    canvas.save();
    canvas.clipRRect(
      RRect.fromRectAndRadius(awning, Radius.circular(w * 0.035)),
    );
    for (var i = 0; i < 6; i++) {
      paint.color = i.isEven ? _emerald : Colors.white;
      canvas.drawRect(
        Rect.fromLTWH(
          awning.left + i * awning.width / 6,
          awning.top,
          awning.width / 6,
          awning.height,
        ),
        paint,
      );
    }
    canvas.restore();

    for (var i = 0; i < 6; i++) {
      paint.color = i.isEven ? _emerald : Colors.white;
      canvas.drawCircle(
        Offset(
          awning.left + (i + 0.5) * awning.width / 6,
          awning.bottom,
        ),
        awning.width / 12,
        paint,
      );
    }

    paint.color = _dark.withValues(alpha: 0.85);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        Rect.fromLTWH(w * 0.41, h * 0.60, w * 0.18, h * 0.24),
        topLeft: Radius.circular(w * 0.03),
        topRight: Radius.circular(w * 0.03),
      ),
      paint,
    );

    paint.color = _mint;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.23, h * 0.60, w * 0.13, h * 0.12),
        Radius.circular(w * 0.02),
      ),
      paint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.64, h * 0.60, w * 0.13, h * 0.12),
        Radius.circular(w * 0.02),
      ),
      paint,
    );

    paint.color = _emerald;
    canvas.drawCircle(Offset(w * 0.87, h * 0.68), w * 0.05, paint);
    canvas.drawCircle(Offset(w * 0.92, h * 0.74), w * 0.04, paint);
    paint.color = _dark;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.84, h * 0.74, w * 0.08, h * 0.06),
        Radius.circular(w * 0.015),
      ),
      paint,
    );

    paint.color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(Offset(w * 0.50, h * 0.33), w * 0.03, paint);
  }

  @override
  bool shouldRepaint(covariant _StoreIllustrationPainter oldDelegate) => false;
}
