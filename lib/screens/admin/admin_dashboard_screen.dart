import 'package:flutter/material.dart';

import '../../componants/admin_bottom_nav.dart';
import '../../componants/dashed_border.dart';
import '../../models/admin_lab_model.dart';
import '../../models/user_model.dart';
import '../../services/admin_lab_service.dart';
import '../../services/auth_service.dart';
import '../../services/firestore_user_repository.dart';
import '../shared/profile_screen.dart';
import 'lab_calibration_screen.dart' as calibration;
import 'manage_users_screen.dart';

/// Campus Atlas — لوحة تحكم الأدمن: خريطة المعامل المعايَرة + كارت لكل معمل.
class AdminDashboardScreen extends StatefulWidget {
  /// اختياريين: لو اتبعتوا (مثلاً في الـ preview) بيتستخدموا،
  /// غير كده الاسم بيتجاب من Firestore للأدمن اللي عامل login.
  final String? adminName;
  final String? adminTitle;
  final int navIndex;
  final ValueChanged<int>? onNavTap;
  final VoidCallback? onCalibrateTap;
  final ValueChanged<AdminLabModel>? onRecalibrateTap;

  const AdminDashboardScreen({
    super.key,
    this.adminName,
    this.adminTitle,
    this.navIndex = 0,
    this.onNavTap,
    this.onCalibrateTap,
    this.onRecalibrateTap,
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  // نفس لوحة ألوان Parchment المستخدمة في شاشات الـ TA
  static const Color _bgParchment = Color(0xFFE8D2A5);
  static const Color _bgGlow = Color(0xFFF3E2BE);
  static const Color _cardSurface = Color(0xFFF3E2BE);
  static const Color _innerBox = Color(0xFFDAB878);
  static const Color _divider = Color(0xFFA8894F);
  static const Color _cardBorder = Color(0xFF7D5D3B);
  static const Color _inkDark = Color(0xFF3A2416);
  static const Color _inkMuted = Color(0xFF6E5238);
  static const Color _accentRed = Color(0xFF8C2D2D);
  static const Color _okBg = Color(0xFFD6E8DC);
  static const Color _okText = Color(0xFF1F6E4A);
  static const Color _driftBg = Color(0xFFEBCFD6);
  static const Color _driftText = Color(0xFF8C3A5A);

  List<AdminLabModel> _labs = [];
  bool _isLoading = true;
  String? _labsError; // لو فشل تحميل المعامل من الـ Realtime Database
  bool _statsMissing = false; // true لو إحصائيات البصمات (RTDB) ماتحمّلتش

  // بيانات الأدمن الحقيقية من Firestore (collection: users)
  AppUser? _admin;

  String get _adminName => widget.adminName ?? _admin?.name ?? 'Admin';
  String get _adminTitle => widget.adminTitle ?? _admin?.roleLabel ?? 'Admin';

  @override
  void initState() {
    super.initState();
    _loadAdmin();
    _loadLabs();
  }

  Future<void> _loadAdmin() async {
    try {
      final user = await AuthService.instance.getCurrentUser();
      if (!mounted) return;
      setState(() => _admin = user);
    } catch (_) {
      // لو Firebase مش متهيّأ (preview) أو في error، بنكمّل بالقيم الافتراضية.
    }
  }

  Future<void> _loadLabs() async {
    try {
      final data = await AdminLabService.instance.fetchLabs();
      if (!mounted) return;
      setState(() {
        _labs = data;
        _statsMissing = !AdminLabService.instance.lastStatsLoaded;
        _labsError = null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final reason = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _labsError = 'Could not load labs.\n$reason\nPull down to retry.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgParchment,
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.3),
            radius: 1.1,
            colors: [_bgGlow, _bgParchment],
            stops: [0.0, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: _inkDark))
              : RefreshIndicator(
                  color: _inkDark,
                  onRefresh: _loadLabs,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildMapCard(),
                        if (_labsError != null && _labs.isEmpty) ...[
                          const SizedBox(height: 16),
                          _buildMessageCard(_labsError!),
                        ] else if (_labs.isEmpty) ...[
                          const SizedBox(height: 16),
                          _buildMessageCard('No labs found in the database.'),
                        ],
                        if (_statsMissing && _labs.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          _buildMessageCard(
                              'Calibration stats are unavailable (could not read the Realtime Database).'),
                        ],
                        for (final lab in _labs) ...[
                          const SizedBox(height: 16),
                          _buildLabCard(lab),
                        ],
                      ],
                    ),
                  ),
                ),
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
        currentIndex: widget.navIndex,
        onTap: _handleNavTap,
      ),
    );
  }

  /// لو في onNavTap من بره (زي preview) بنناديه، وإلا بنفتح الشاشة المناسبة.
  void _handleNavTap(int index) {
    if (widget.onNavTap != null) {
      widget.onNavTap!(index);
      return;
    }
    switch (index) {
      case 1:
        _openCalibration();
        break;
      case 2:
        _push(ManageUsersScreen(repository: FirestoreUserRepository()));
        break;
      case 3:
        _push(const ProfileScreen());
        break;
    }
  }

  /// بعد الرجوع من المعايرة بنحدّث المعامل من الـ Realtime Database.
  void _openCalibration() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const calibration.HomePage()))
      .then((_) {
    if (mounted) _loadLabs();
  });

  void _push(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  // ---------------- Header ----------------
  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'CAMPUS ATLAS',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                  letterSpacing: 0.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                '$_adminName · $_adminTitle',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                  color: _inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: _inkDark,
          borderRadius: BorderRadius.circular(4),
          child: InkWell(
            borderRadius: BorderRadius.circular(4),
            onTap: widget.onCalibrateTap ?? _openCalibration,
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.wifi_tethering, size: 15, color: _bgGlow),
                  SizedBox(width: 5),
                  Text(
                    'Calibrate',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _bgGlow,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ---------------- Map card ----------------
  Widget _buildMapCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _inkDark, width: 2),
        boxShadow: const [
          BoxShadow(
            color: Color(0x263A2416),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Calibrated Laboratory Map',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
              Text(
                '${_labs.where((l) => l.isActive).length} Active Beacons',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontStyle: FontStyle.italic,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _accentRed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _innerBox,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _divider, width: 1),
            ),
            child: DashedBorder(
              color: _cardBorder,
              radius: 2,
              child: SizedBox(
                height: 78,
                child: _labs.isEmpty
                    ? const Center(
                        child: Text(
                          'No beacons',
                          style: TextStyle(
                            fontFamily: 'Georgia',
                            fontStyle: FontStyle.italic,
                            fontSize: 12,
                            color: _inkMuted,
                          ),
                        ),
                      )
                    : LayoutBuilder(
                        builder: (context, c) {
                          // خلايا بعرض ثابت (أقل حاجة 78) والخريطة بتتحرك أفقيًا
                          // لو المعامل كتير.
                          final cellW = (c.maxWidth / _labs.length)
                              .clamp(78.0, double.infinity)
                              .toDouble();
                          return SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (int i = 0; i < _labs.length; i++) ...[
                                  if (i > 0)
                                    const DashedVerticalLine(
                                        color: _cardBorder),
                                  SizedBox(
                                    width: cellW,
                                    child: _MapCell(lab: _labs[i]),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageCard(String text) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _cardBorder, width: 1.5),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Georgia',
          fontStyle: FontStyle.italic,
          fontSize: 13,
          color: _inkMuted,
        ),
      ),
    );
  }

  // ---------------- Lab card ----------------
  Widget _buildLabCard(AdminLabModel lab) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardSurface,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _cardBorder, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x263A2416),
            offset: Offset(0, 3),
            blurRadius: 6,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      lab.name.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: _inkDark,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      lab.subtitle,
                      style: const TextStyle(
                        fontFamily: 'Georgia',
                        fontSize: 11.5,
                        color: _inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _statusBadge(lab),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: _innerBox,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _divider, width: 1),
            ),
            child: !lab.hasStats
                ? const Text(
                    'No fingerprints recorded for this lab yet.',
                    style: TextStyle(
                      fontFamily: 'Georgia',
                      fontStyle: FontStyle.italic,
                      fontSize: 12,
                      color: _inkMuted,
                    ),
                  )
                : Row(
                    children: [
                      Expanded(
                        child: _StatCell(label: 'avgM', value: lab.avgM!),
                      ),
                      Expanded(
                        child: _StatCell(label: 'avgV', value: lab.avgV!),
                      ),
                      Expanded(
                        child: _StatCell(label: 'avgH', value: lab.avgH!),
                      ),
                    ],
                  ),
          ),
          if (lab.hasDrift || lab.isNotCalibrated) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: InkWell(
                onTap: () {
                  if (widget.onRecalibrateTap != null) {
                    widget.onRecalibrateTap!(lab);
                  } else {
                    _openCalibration();
                  }
                },
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                  child: Text(
                    lab.hasDrift ? 'Recalibrate Lab →' : 'Calibrate Lab →',
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _accentRed,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _statusBadge(AdminLabModel lab) {
    final Color fg;
    final Color bg;
    final String text;
    if (lab.hasDrift) {
      fg = _driftText;
      bg = _driftBg;
      text = 'Drift Alert';
    } else if (lab.isNotCalibrated) {
      fg = _inkMuted;
      bg = _innerBox;
      text = 'Not Calibrated';
    } else {
      fg = _okText;
      bg = _okBg;
      text = 'Calibrated';
    }
    return DashedBorder(
      color: fg,
      background: bg,
      radius: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        child: Text(
          text,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// خانة معمل واحد داخل الخريطة: beacon + اسم الغرفة.
class _MapCell extends StatelessWidget {
  final AdminLabModel lab;
  const _MapCell({required this.lab});

  @override
  Widget build(BuildContext context) {
    final dot = lab.hasDrift
        ? const Color(0xFFC2547A)
        : (lab.isNotCalibrated || !lab.isActive)
            ? const Color(0xFF9A8A78)
            : const Color(0xFF2E8B8B);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0xFFF3E2BE),
            border: Border.all(color: const Color(0xFF3A2416), width: 1.5),
          ),
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: dot,
              border: Border.all(color: const Color(0xFF3A2416), width: 1),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          lab.mapLabel,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
            color: Color(0xFF3A2416),
          ),
        ),
      ],
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final double value;
  const _StatCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 11,
            color: Color(0xFF6E5238),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          AdminLabModel.formatMicroTesla(value),
          style: const TextStyle(
            fontFamily: 'Georgia',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF3A2416),
          ),
        ),
      ],
    );
  }
}
