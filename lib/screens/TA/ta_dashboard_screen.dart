
import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'controllers/ta_dashboard_controller.dart';
import 'ta_reports_screen.dart';
import '../shared/profile_screen.dart';
import '../../models/ta_report_model.dart';
import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TaDashboardScreen extends StatefulWidget {
  const TaDashboardScreen({super.key});

  @override
  State<TaDashboardScreen> createState() => _TaDashboardScreenState();

}

class _TaDashboardScreenState extends State<TaDashboardScreen> {
  final TaDashboardController controller =
    Get.put(TaDashboardController());

   final int _selectedNavIndex = 0;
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

final TextEditingController _searchController = TextEditingController();

String _taName = 'Loading...';

StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _userSubscription;

@override
void initState() {
  super.initState();

  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    _taName = 'User';
    return;
  }

  _userSubscription = FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .snapshots()
      .listen((doc) {
    if (!mounted) return;

    final name = doc.data()?['name']?.toString().trim();

    setState(() {
      _taName = (name != null && name.isNotEmpty)
          ? name
          : 'User';
    });
  });
}

  @override
void dispose() {
  _userSubscription?.cancel();
  _searchController.dispose();
  super.dispose();
}

  Future<void> _pickDate() async {
  final picked = await showDatePicker(
    context: context,
    initialDate: controller.selectedDate.value,
    firstDate: DateTime(2020),
    lastDate: DateTime(2035),
  );

  if (picked != null) {
    controller.changeDate(picked);
  }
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
                '$_taName · Teaching Assistant',
                style: _body(12.5, style: FontStyle.italic),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
       Padding(
  padding: const EdgeInsets.only(top: 2),
  child: Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xFFF3E2BE),
      borderRadius: BorderRadius.circular(4),
      border: Border.all(
        color: const Color(0xFF7D5D3B),
        width: 1,
      ),
    ),
    child: const Text(
      'Read-Only',
      style: TextStyle(
        fontFamily: 'Georgia',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: Color(0xFF3A2416),
      ),
    ),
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
            Text(
              'Laboratory',
              style: _body(12.5, weight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final labs = controller.labs;
              final selectedLab = controller.selectedLab.value;

              return _fieldBox(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: labs.contains(selectedLab) ? selectedLab : null,
                    isExpanded: true,
                    isDense: true,
                    dropdownColor: _bgCenter,
                    icon: const Icon(
                      Icons.keyboard_arrow_down,
                      size: 16,
                      color: _darkBrown,
                    ),
                    style: _body(13),
                    hint: Text('No laboratories', style: _body(13)),
                    items: labs.map((lab) {
                      return DropdownMenuItem(
                        value: lab,
                        child: Text(
                          lab,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        controller.changeLab(value);
                      }
                    },
                  ),
                ),
              );
            }),
          ],
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Date',
              style: _body(12.5, weight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Obx(() {
              final date = controller.selectedDate.value;
              final formattedDate =
                  '${date.day.toString().padLeft(2, '0')}/'
                  '${date.month.toString().padLeft(2, '0')}/'
                  '${date.year}';

              return InkWell(
                onTap: _pickDate,
                child: _fieldBox(
                  child: Text(formattedDate, style: _body(13)),
                ),
              );
            }),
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
              onChanged: controller.changeSearchQuery,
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
  return Obx(() {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            'Total Enrolled',
            controller.totalEnrolled,
            _darkBrown,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statCard(
            'Checked In',
            controller.checkedIn,
            _green,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _statCard(
            'Absent',
            controller.absent,
            _maroon,
          ),
        ),
      ],
    );
  });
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
    return Obx(() {
      final list = controller.filteredStudents;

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
                      child: _smallCaps(
                        'Checked-In Scholars',
                        16,
                        spacing: 0.4,
                      ),
                    ),
                    Text(
                      '${list.length} of ${controller.checkedIn}',
                      style: _body(12, weight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
              if (controller.isLoading.value)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                )
              else if (controller.errorMessage.value.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Error: ${controller.errorMessage.value}',
                    style: _body(13, color: _maroon),
                  ),
                )
              else if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No attendance records found.',
                    style: _body(13, color: _mutedBrown),
                  ),
                )
              else
                for (int i = 0; i < list.length; i++)
                  _buildRow(
                    list[i],
                    isLast: i == list.length - 1,
                  ),
            ],
          ),
        ),
      );
    });
  }

  Widget _buildRow(
    StudentAttendanceEntry student, {
    required bool isLast,
  }) {
    final late = student.isLate;

    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: _borderBrown.withValues(alpha: 0.6),
                  width: 1,
                ),
              ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _smallCaps(student.fullName, 16.5, spacing: 0.3),
                const SizedBox(height: 3),
                Text(
                  'ID ${student.universityId}',
                  style: _body(11.5, weight: FontWeight.bold),
                ),
              ],
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                student.formattedTime,
                style: _body(12.5, weight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              _DashedBox(
                color: late ? _maroon : _green,
                fill: late
                    ? _maroon.withValues(alpha: 0.15)
                    : _green.withValues(alpha: 0.15),
                radius: 3,
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 2,
                ),
                child: Text(
                  late ? 'Late' : 'On Time',
                  style: _body(
                    10.5,
                    weight: FontWeight.bold,
                    color: late ? _maroon : _green,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


// ------------------------------------------------------------- Bottom nav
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