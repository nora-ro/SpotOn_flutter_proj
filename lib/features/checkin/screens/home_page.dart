import 'package:flutter/material.dart';
import '../data/repository.dart';
import '../matcher.dart';
import '../models.dart';
import '../sensor_reader.dart';
import '../theme.dart';
import '../widgets/widgets.dart';
import '../../../core/app_colors.dart';
import '../../../screens/student/student_history_screen.dart';
import '../../../services/firestore_attendance_repository.dart';
import '../../../componants/widgets.dart' show RoleBottomNav;
import '../../../models/user_model.dart' show UserRole;
import '../../../screens/shared/profile_screen.dart';

enum Phase { loading, idle, scanning, done }

class _View {
  final String chip;
  final ChipKind chipKind;
  final IconData chipIcon;
  final String title;
  final String? subtitle;
  final String? script;
  final MapState map;
  final String mapLabel;
  const _View({
    required this.chip,
    required this.chipKind,
    required this.chipIcon,
    required this.title,
    this.subtitle,
    this.script,
    required this.map,
    required this.mapLabel,
  });
}

class HomePage extends StatefulWidget {
  final CheckInRepository repo;
  final StudentProfile profile;
  final Future<void> Function()? onSignOut;
  const HomePage(
      {super.key, required this.repo, required this.profile, this.onSignOut});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static const _captureTime = Duration(seconds: 5);

  final MagneticReader reader = MagneticReader();
  MagneticMatcher? matcher;
  Phase phase = Phase.loading;
  double progress = 0;
  MatchResult? result;
  List<CheckInRecord> recent = [];
  StudentProfile get profile => widget.profile;
  String? loadError;

  @override
  void initState() {
    super.initState();
    reader.start();
    _init();
  }

  @override
  void dispose() {
    reader.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final labs = await widget.repo.loadLabs();
      matcher = MagneticMatcher(labs);
    } catch (e) {
      loadError = 'Could not load lab data: $e';
    }
    recent = await widget.repo.checkIns(limit: 20);
    if (!mounted) return;
    setState(() => phase = Phase.idle);
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));
  }

  // ---------- Check In ----------
  Future<void> _checkIn() async {
    final mt = matcher;
    if (mt == null || phase == Phase.scanning || phase == Phase.loading) return;
    if (!reader.hasData) {
      _snack('Waiting for the magnetic sensor. Move the phone a little and try again.');
      return;
    }
    setState(() {
      phase = Phase.scanning;
      progress = 0;
      result = null;
    });
    final feat = await reader.capture(
      duration: _captureTime,
      onProgress: (p) {
        if (mounted) setState(() => progress = p);
      },
    );
    if (!mounted) return;
    if (feat == null) {
      setState(() => phase = Phase.idle);
      _snack('Not enough sensor samples. Please try again.');
      return;
    }
    final res = mt.decide(feat);
    setState(() {
      result = res;
      phase = Phase.done;
    });

    // التسجيل: بنسجل أقرب معمل دايما. برا المعامل/مفيش داتا => مفيش تسجيل.
    if (res.status == MatchStatus.sure) {
      final best = res.best!;
      final lab = mt.labByName(best.name);
      final rec = CheckInRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        labId: lab?.id ?? '',
        labName: best.name,
        labTitle: lab?.title ?? best.name,
        time: DateTime.now(),
        status: CheckInRecord.verified,
        confident: res.confident,
        studentId: profile.id,
        studentName: profile.name,
        reading: feat,
        score: best.score,
      );
      try {
        await widget.repo.saveCheckIn(rec);
        recent = await widget.repo.checkIns(limit: 20);
        if (mounted) setState(() {});
        _snack('Attendance recorded.');
      } catch (e) {
        _snack('Could not save attendance: $e');
      }
    }
  }

  // ---------- العرض ----------
  _View _view() {
    if (phase == Phase.loading) {
      return const _View(
        chip: 'Loading',
        chipKind: ChipKind.neutral,
        chipIcon: Icons.hourglass_empty,
        title: 'Loading lab data…',
        map: MapState.idle,
        mapLabel: '…',
      );
    }
    if (loadError != null || matcher == null || matcher!.labs.isEmpty) {
      return _View(
        chip: 'No data',
        chipKind: ChipKind.bad,
        chipIcon: Icons.error_outline,
        title: 'No lab data yet',
        subtitle: loadError ?? 'Add lab fingerprints to the database first.',
        map: MapState.idle,
        mapLabel: '—',
      );
    }
    if (phase == Phase.scanning) {
      return const _View(
        chip: 'Reading…',
        chipKind: ChipKind.neutral,
        chipIcon: Icons.sensors,
        title: 'Hold still…',
        subtitle: 'Keep the phone steady while the magnetic field is measured.',
        map: MapState.idle,
        mapLabel: '…',
      );
    }
    final r = result;
    if (phase == Phase.idle || r == null) {
      return const _View(
        chip: 'Ready',
        chipKind: ChipKind.neutral,
        chipIcon: Icons.radio_button_checked,
        title: 'Where am I?',
        subtitle: 'Tap Check In to read the magnetic field and find your lab.',
        map: MapState.idle,
        mapLabel: '?',
      );
    }
    switch (r.status) {
      case MatchStatus.sure:
        final lab = matcher!.labByName(r.best!.name);
        return _View(
          chip: 'Matched',
          chipKind: ChipKind.good,
          chipIcon: Icons.check_circle,
          title: lab?.title ?? r.best!.name,
          subtitle: lab?.subtitle,
          script: 'You are here',
          map: MapState.sure,
          mapLabel: lab?.mapLabel ?? r.best!.name,
        );
      case MatchStatus.outside:
        return const _View(
          chip: 'No match',
          chipKind: ChipKind.bad,
          chipIcon: Icons.location_off_outlined,
          title: 'Outside the labs',
          subtitle: 'This reading is far from every registered lab.',
          map: MapState.outside,
          mapLabel: 'OUTSIDE',
        );
      case MatchStatus.noData:
        return const _View(
          chip: 'No data',
          chipKind: ChipKind.bad,
          chipIcon: Icons.error_outline,
          title: 'No lab data yet',
          map: MapState.idle,
          mapLabel: '—',
        );
    }
  }

  Widget _readingBox() {
    Widget cell(String label, double? v) => Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    fontFamily: F.body,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                    color: C.muted)),
            const SizedBox(height: 6),
            Text(v == null ? '— µT' : '${v.toStringAsFixed(1)} µT',
                style: const TextStyle(
                    fontFamily: F.body,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                    color: C.ink)),
          ]),
        );
    return ValueListenableBuilder<LiveReading?>(
      valueListenable: reader.live,
      builder: (_, live, __) {
        final r = (phase == Phase.done) ? result?.reading : null;
        final m = r?.m ?? live?.m;
        final v = r?.v ?? live?.v;
        final h = r?.h ?? live?.h;
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          decoration: BoxDecoration(
            color: C.tan,
            border: Border.all(color: C.tanLine),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(children: [
            cell('M (Mag)', m),
            cell('V (Vert)', v),
            cell('H (Horiz)', h),
          ]),
        );
      },
    );
  }

  Widget _card() {
    final v = _view();
    final scanning = phase == Phase.scanning;
    final canTap = phase == Phase.idle || phase == Phase.done;
    return Container(
      decoration: BoxDecoration(
        color: C.card,
        border: Border.all(color: C.brown, width: 2.5),
        borderRadius: BorderRadius.circular(6),
        boxShadow: const [
          BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        // الجزء العلوي: الحالة + الخريطة
        Container(
          padding: const EdgeInsets.all(16),
          decoration: const BoxDecoration(
            color: Color(0xFFDFC48F),
            border: Border(bottom: BorderSide(color: C.tanLine)),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Flexible(
                child: Text('Detected Lab Status',
                    style: TextStyle(
                        fontFamily: F.body,
                        fontWeight: FontWeight.w600,
                        fontSize: 18,
                        color: C.brown)),
              ),
              StatusChip(v.chip, v.chipKind, icon: v.chipIcon),
            ]),
            const SizedBox(height: 14),
            LabMap(state: v.map, label: v.mapLabel),
          ]),
        ),
        // الجزء السفلي: الاسم + القراءات + الزرار
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Text(v.title,
                    style: const TextStyle(
                        fontFamily: F.sc,
                        fontWeight: FontWeight.w700,
                        fontSize: 34,
                        height: 1.05,
                        color: C.ink)),
              ),
              if (v.script != null) ...[
                const SizedBox(width: 8),
                Transform.rotate(
                  angle: -0.06,
                  child: Text(v.script!,
                      style: TextStyle(
                          fontFamily: F.script,
                          fontSize: 28,
                          height: 1.0,
                          color: v.map == MapState.unsure ? C.amber : C.green)),
                ),
              ],
            ]),
            if (v.subtitle != null) ...[
              const SizedBox(height: 10),
              Text(v.subtitle!,
                  style: const TextStyle(
                      fontFamily: F.body, fontSize: 19, color: C.brown)),
            ],
            const SizedBox(height: 20),
            _readingBox(),
            const SizedBox(height: 18),
            SizedBox(
              height: 58,
              child: FilledButton.icon(
                onPressed: canTap ? _checkIn : null,
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF362419),
                  foregroundColor: C.card,
                  disabledBackgroundColor: const Color(0xFF6B5443),
                  disabledForegroundColor: C.card,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                    side: const BorderSide(color: C.brown, width: 1.5),
                  ),
                ),
                icon: const Icon(Icons.verified, size: 26),
                label: Text(
                  scanning
                      ? 'Reading… ${(_captureTime.inSeconds * (1 - progress)).ceil()}s'
                      : (phase == Phase.done ? 'Check In Again' : 'Check In'),
                  style: const TextStyle(
                      fontFamily: F.body, fontWeight: FontWeight.w600, fontSize: 24),
                ),
              ),
            ),
            if (scanning) ...[
              const SizedBox(height: 10),
              LinearProgressIndicator(
                value: progress,
                minHeight: 5,
                color: C.maroon,
                backgroundColor: C.tan,
              ),
            ],
            ValueListenableBuilder<String?>(
              valueListenable: reader.error,
              builder: (_, err, __) => err == null
                  ? const SizedBox.shrink()
                  : Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(err,
                          style: const TextStyle(
                              fontFamily: F.body, fontSize: 16, color: C.maroon)),
                    ),
            ),
            const SizedBox(height: 18),
            _lastAttendance(),
          ]),
        ),
      ]),
    );
  }

  Widget _lastAttendance() {
    final last = recent.isEmpty ? null : recent.first;
    return DashedBox(
      border: C.green,
      fill: C.greenBg,
      radius: 4,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(children: [
        const Icon(Icons.schedule, color: C.green, size: 26),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
              last == null ? 'No attendance recorded yet' : 'Last Attendance Recorded',
              style: const TextStyle(
                  fontFamily: F.body,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: C.ink)),
        ),
        if (last != null)
          Text(fmtTime(last.time),
              style: const TextStyle(
                  fontFamily: F.body,
                  fontWeight: FontWeight.w700,
                  fontSize: 19,
                  color: C.ink)),
      ]),
    );
  }
  void _onNav(int i) {
    if (i == 1) {
      _openJournal();
    } else if (i == 2) {
      Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const ProfileScreen()));
    }
  }
  // الجورنال: شاشة التيم بتقرا من attendance_logs
  void _openJournal() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StudentHistoryScreen(
        repository: FirestoreAttendanceRepository(
            uid: profile.uid.isEmpty ? null : profile.uid),
      ),
    ));
  }
  Widget _recent() {
    final items = recent.take(3).toList();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        const Text('Recent Check-ins',
            style: TextStyle(
                fontFamily: F.sc,
                fontWeight: FontWeight.w700,
                fontSize: 28,
                color: C.ink)),
        TextButton(
          onPressed: _openJournal,
          child: const Text('View Journal',
              style: TextStyle(
                  fontFamily: F.body,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                  color: C.maroon)),
        ),
      ]),
      const SizedBox(height: 8),
      if (items.isEmpty)
        const DashedBox(
          border: C.tanLine,
          radius: 6,
          padding: EdgeInsets.all(18),
          child: Text('No check-ins yet. Tap Check In above.',
              style: TextStyle(fontFamily: F.body, fontSize: 18, color: C.muted)),
        )
      else
        for (final rec in items) RecordTile(rec),
    ]);
  }

  // ---------- الهيدر ----------
  Widget _header() {
    final name = profile.name.isEmpty ? 'Student' : profile.name;
    final id = profile.id.isEmpty ? '—' : profile.id;
    return Row(children: [
      GestureDetector(
        onTap: _showInfo,
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: C.maroon,
            shape: BoxShape.circle,
            border: Border.all(color: C.tanLine, width: 3),
          ),
          child: const Icon(Icons.explore_outlined, color: C.card, size: 30),
        ),
      ),
      const SizedBox(width: 14),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('SpotOn',
              style: TextStyle(
                  fontFamily: F.sc,
                  fontWeight: FontWeight.w700,
                  fontSize: 34,
                  height: 1.0,
                  letterSpacing: 1,
                  color: C.ink)),
          const SizedBox(height: 4),
          Text('$name · ID $id',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontFamily: F.body, fontSize: 18, color: C.brown)),
        ]),
      ),
      const SizedBox(width: 8),
      widget.repo.isRemote
          ? const StatusChip('Synced', ChipKind.neutral, icon: Icons.cloud_done_outlined)
          : const StatusChip('On device', ChipKind.neutral, icon: Icons.phone_android),
      if (widget.onSignOut != null)
        IconButton(
          tooltip: 'Sign out',
          onPressed: _confirmSignOut,
          icon: const Icon(Icons.logout, color: C.brown),
        ),
    ]);
  }

  Future<void> _confirmSignOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign out?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sign out')),
        ],
      ),
    );
    if (ok == true) await widget.onSignOut?.call();
  }

  void _showInfo() {
    final m = matcher;
    final text = m == null
        ? 'No data loaded.'
        : 'Labs: ${m.labs.length}\n'
            'Fingerprints: ${m.pointCount}\n'
            'Max distance: ${m.maxDist.toStringAsFixed(1)} µT\n'
            'Min margin: ${m.minMargin.toStringAsFixed(1)} µT\n'
            'Self-test accuracy: ${(m.selfTestAccuracy * 100).round()}%\n\n'
            'Self-test removes one fingerprint and classifies it with the rest. '
            'A low value means labs overlap magnetically, so the closest lab '
            'may sometimes be a neighbouring one.';
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Matcher info'),
        content: Text(text),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK'))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [C.bg1, C.bg1, C.bg2],
            stops: [0, 0.65, 1],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              _header(),
              const SizedBox(height: 28),
              _card(),
              const SizedBox(height: 28),
              _recent(),
            ],
          ),
        ),

      ),
      bottomNavigationBar: RoleBottomNav(
        role: UserRole.student,
        currentIndex: 0,
        onTap: _onNav,
      ),
    );
  }
}
