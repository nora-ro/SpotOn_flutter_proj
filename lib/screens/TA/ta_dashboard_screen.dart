
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'ta_reports_screen.dart';
import '../shared/profile_screen.dart';
class TaDashboardScreen extends StatefulWidget {
  const TaDashboardScreen({super.key});

  @override
  State<TaDashboardScreen> createState() => _TaDashboardScreenState();
}

class _TaDashboardScreenState extends State<TaDashboardScreen> {
  // ------------------------------------------- Colors
  static const Color _bgCenter = Color(0xFFF6E9CC);
  static const Color _bgMid = Color(0xFFD8BC8A);
  static const Color _cardBg = Color(0xFFF6E9CC);
  static const Color _darkBrown = Color(0xFF4A3021);
  static const Color _borderBrown = Color(0xFF8C6D46);

  // Extra accents used only on this screen
  static const Color _mutedBrown = Color(0xFF806B54);
  static const Color _green = Color(0xFF284B32);
  static const Color _maroon = Color(0xFF7A3B35);

  // ------------------------------------------------------------ Typography
  static const String _font = 'Georgia';

  TextStyle _body(double size,
          {FontWeight weight = FontWeight.w500,
          Color color = _darkBrown,
          FontStyle style = FontStyle.normal}) =>
      TextStyle(
        fontFamily: _font,
        fontSize: size,
        fontWeight: weight,
        fontStyle: style,
        color: color,
      );

  // Simulated small caps: lowercase letters become smaller capitals.
  Widget _smallCaps(
    String text,
    double size, {
    Color color = _darkBrown,
    double spacing = 0,
    FontWeight weight = FontWeight.w700,
  }) {
    final small = size * 0.78;
    TextStyle style(double s) => TextStyle(
          fontFamily: _font,
          fontSize: s,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
        );

    final spans = <TextSpan>[];
    for (final ch in text.split('')) {
      final isLower = ch != ch.toUpperCase();
      spans.add(TextSpan(
        text: ch.toUpperCase(),
        style: style(isLower ? small : size),
      ));
    }

    return Text.rich(
      TextSpan(children: spans),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  // ------------------------------------------------------------------ State
  static const List<String> _labs = [
    'Embedded Systems Lab',
    'Digital Logic Lab',
    'Circuits Lab',
  ];

  String _selectedLab = _labs.first;
  DateTime _selectedDate = DateTime.now();
  int _selectedNavIndex = 0;
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  // Summary numbers (replace with real data later)
  final int _totalPresent = 24;
  final int _totalVerified = 23;
  final int _totalPending = 1;

  final List<Map<String, String>> _students = [
    {
      'name': 'Nadia El-Masry',
      'id': '20230418',
      'time': '09:14:22 AM',
      'status': 'Matched',
      'lab': 'Embedded Systems Lab',
    },
    {
      'name': 'Omar Farouk',
      'id': '20230192',
      'time': '09:12:08 AM',
      'status': 'Matched',
      'lab': 'Embedded Systems Lab',
    },
    {
      'name': 'Laila Sherif',
      'id': '20230845',
      'time': '09:09:51 AM',
      'status': 'Offline Sync',
      'lab': 'Embedded Systems Lab',
    },
    {
      'name': 'Youssef Adel',
      'id': '20230511',
      'time': '09:04:19 AM',
      'status': 'Matched',
      'lab': 'Embedded Systems Lab',
    },
  ];

  List<Map<String, String>> get _filteredStudents {
    final q = _query.trim().toLowerCase();
    return _students.where((s) {
      final labOk = s['lab'] == _selectedLab;
      final searchOk = q.isEmpty ||
          s['name']!.toLowerCase().contains(q) ||
          s['id']!.contains(q);
      return labOk && searchOk;
    }).toList();
  }

  String get _formattedDate {
    final d = _selectedDate.day.toString().padLeft(2, '0');
    final m = _selectedDate.month.toString().padLeft(2, '0');
    return '$d /$m /${_selectedDate.year}';
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: _darkBrown,
            onPrimary: Colors.white,
            surface: _bgCenter,
            onSurface: _darkBrown,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  // ------------------------------------------------------------------ Build
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,

        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.15),
            radius: 1.1,
            colors: [_bgCenter, _bgMid],
            stops: [0.35, 1.0],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(),
                const SizedBox(height: 20),
                _buildFilters(),
                const SizedBox(height: 16),
                _buildSearch(),
                const SizedBox(height: 16),
                _buildStats(),
                const SizedBox(height: 16),
                _buildLedger(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  // ----------------------------------------------------------------- Header
  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ATTENDANCE LEDGER',
                style: _body(20, weight: FontWeight.bold)
                    .copyWith(letterSpacing: 1.1),
              ),
              const SizedBox(height: 2),
              Text(
                'Karim Mansour · Teaching Assistant',
                style: _body(12.5, style: FontStyle.italic),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: _DashedBox(
            color: _darkBrown,
            radius: 3,
            fill: _cardBg,
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            child: Text('Read-Only', style: _body(11, weight: FontWeight.bold)),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------- Filters
  Widget _buildFilters() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Laboratory',
                  style: _body(12.5, weight: FontWeight.bold)),
              const SizedBox(height: 6),
              _fieldBox(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedLab,
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: _bgCenter,
                    icon: const Icon(Icons.keyboard_arrow_down,
                        size: 16, color: _darkBrown),
                    style: _body(13),
                    items: _labs
                        .map((l) => DropdownMenuItem(
                              value: l,
                              child: Text(l, overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedLab = v);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Date', style: _body(12.5, weight: FontWeight.bold)),
              const SizedBox(height: 6),
              InkWell(
                onTap: _pickDate,
                child: _fieldBox(
                  child: Text(_formattedDate, style: _body(13)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }


  Widget _fieldBox({required Widget child}) {
    return Container(
      height: 42,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _bgCenter.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _borderBrown.withValues(alpha: 0.7)),
      ),
      child: child,
    );
  }

  // ----------------------------------------------------------------- Search
  Widget _buildSearch() {
    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: _bgCenter.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _borderBrown.withValues(alpha: 0.7)),
      ),
      child: Row(
        children: [
          const Icon(Icons.search, size: 20, color: _darkBrown),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _query = v),
              style: _body(13),
              cursorColor: _darkBrown,
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Search scholar by name or ID...',
                hintStyle: _body(13,
                    color: _darkBrown.withValues(alpha: 0.55)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------------ Stats
  Widget _buildStats() {
    return Row(
      children: [
        Expanded(child: _statCard('Present', _totalPresent, _darkBrown)),
        const SizedBox(width: 9),
        Expanded(child: _statCard('Verified', _totalVerified, _green)),
        const SizedBox(width: 9),
        Expanded(child: _statCard('Pending', _totalPending, _maroon)),
      ],
    );
  }

  Widget _statCard(String label, int value, Color valueColor) {
    return Container(
      height: 72,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 8),
      decoration: BoxDecoration(
        color: _cardBg.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _borderBrown, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: _body(11.5, weight: FontWeight.bold)),
          const Spacer(),
          Text(
            '$value',
            style: _body(24, weight: FontWeight.bold, color: valueColor)
                .copyWith(height: 1),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------------- Ledger
  Widget _buildLedger() {
    final list = _filteredStudents;

    return Container(
      decoration: BoxDecoration(
        color: _cardBg.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _darkBrown, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: _darkBrown.withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4.5),
        child: Column(
          children: [
            // Header
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: _bgMid.withValues(alpha: 0.75),
                border: const Border(
                  bottom: BorderSide(color: _darkBrown, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child:
                        _smallCaps('Checked-In Scholars', 16, spacing: 0.4),
                  ),
                  Text(
                    '${list.length} of $_totalPresent',
                    style: _body(12, weight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            if (list.isEmpty)
              Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No attendance records found.',
                    style: _body(13, color: _mutedBrown)),
              )
            else
              for (int i = 0; i < list.length; i++)
                _buildRow(list[i], isLast: i == list.length - 1),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(Map<String, String> s, {required bool isLast}) {
    final matched = s['status'] == 'Matched';

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                    color: _borderBrown.withValues(alpha: 0.6), width: 1)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _smallCaps(s['name']!, 16.5, spacing: 0.3),
                const SizedBox(height: 3),
                Text('ID ${s['id']}',
                    style: _body(11.5, weight: FontWeight.bold)),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(s['time']!, style: _body(12.5, weight: FontWeight.bold)),
              const SizedBox(height: 4),
              _DashedBox(
                color: matched ? _green : _borderBrown,
                fill: matched
                    ? _green.withValues(alpha: 0.15)
                    : _bgMid.withValues(alpha: 0.9),
                radius: 3,
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                child: Text(
                  s['status']!,
                  style: _body(10.5,
                      weight: FontWeight.bold,
                      color: matched ? _green : _darkBrown),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------- Bottom nav
  Widget _buildBottomNav() {
  return Container(
    decoration: BoxDecoration(
      color: _bgCenter,
      border: const Border(top: BorderSide(color: _darkBrown, width: 1.4)),
      boxShadow: [
        BoxShadow(
          color: _darkBrown.withValues(alpha: 0.16),
          blurRadius: 12,
          offset: const Offset(0, -2),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 60,
        child: Row(
          children: [
            _navItem(0, Icons.fact_check, Icons.fact_check_outlined, 'Dashboard'),
            _navItem(1, Icons.description, Icons.description_outlined, 'Reports'),
            _navItem(2, Icons.badge, Icons.badge_outlined, 'Profile'),
          ],
        ),
      ),
    ),
  );
}

Widget _navItem(
    int index, IconData filledIcon, IconData outlinedIcon, String label) {
  final selected = _selectedNavIndex == index;
  final color = selected ? _maroon : _darkBrown;

  return Expanded(
    child: InkWell(
      onTap: () {
        if (index == 1) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const TaReportsScreen(),
            ),
          );
          return;
        }

        if (index == 2) {

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ProfileScreen(),
            ),
          );
        }
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(selected ? filledIcon : outlinedIcon, size: 24, color: color),
          const SizedBox(height: 4),
          Text(label,
              style: _body(11, weight: FontWeight.bold, color: color)),
        ],
      ),
    ),
  );
}
}

// ---------------------------------------------------------------------------
// Dashed-border container (used by the "Read-Only" and status badges)
// ---------------------------------------------------------------------------
class _DashedBox extends StatelessWidget {
  const _DashedBox({
    required this.child,
    required this.color,
    required this.fill,
    this.radius = 3,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final Color color;
  final Color fill;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedPainter(color: color, fill: fill, radius: radius),
      child: Padding(padding: padding, child: child),
    );
  }
}

class _DashedPainter extends CustomPainter {
  _DashedPainter({
    required this.color,
    required this.fill,
    required this.radius,
  });

  final Color color;
  final Color fill;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    ).deflate(0.5);

    canvas.drawRRect(rrect, Paint()..color = fill);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    const dash = 3.0;
    const gap = 2.0;
    final path = Path()..addRRect(rrect);

    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0, metric.length).toDouble();
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedPainter old) =>
      old.color != color || old.fill != fill || old.radius != radius;
}