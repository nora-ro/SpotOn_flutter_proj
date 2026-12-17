import 'package:flutter/material.dart';
import '../../models/ta_report_model.dart';
import '../../services/report_service.dart';
import '../../componants/ta_bottom_nav.dart';
import 'ta_dashboard_screen.dart';
import '../shared/profile_screen.dart';

class TaReportsScreen extends StatefulWidget {
  final int navIndex;
  final ValueChanged<int>? onNavTap;

  const TaReportsScreen({
    super.key,
    this.navIndex = 1,
    this.onNavTap,
  });

  @override
  State<TaReportsScreen> createState() => _TaReportsScreenState();
}

class _TaReportsScreenState extends State<TaReportsScreen> {

  static const Color _bgParchment = Color(0xFFE8D2A5);
  static const Color _cardSurface = Color(0xFFF3E2BE);
  static const Color _summaryBoxBg = Color(0xFFDAB878);
  static const Color _headerDivider = Color(0xFFA8894F);
  static const Color _cardBorder = Color(0xFF7D5D3B);
  static const Color _inkDark = Color(0xFF3A2416);
  static const Color _inkMuted = Color(0xFF6E5238);
  static const Color _presentBadgeBg = Color(0xFFD6E8DC);
  static const Color _presentText = Color(0xFF1F6E4A);
  static const Color _absentText = Color(0xFF8C2D2D);
  static const Color _reviewBtnBg = Color(0xFFDAB878);
  static const Color _exportBtnBg = Color(0xFF3A2416);
  static const Color _pureWhite = Color(0xFFFFFFFF);

  List<LabReportModel> _reports = [];
  int _selectedIndex = 0;
  bool _isLoading = true;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _loadReports();
  }

  Future<void> _loadReports() async {
    setState(() => _isLoading = true);
    final data = await ReportService.instance.fetchReports();
    if (!mounted) return;
    setState(() {
      _reports = data;
      _selectedIndex = 0;
      _isLoading = false;
    });
  }

  void _handleBottomNavTap(int index) {
    if (widget.onNavTap != null) {
      widget.onNavTap!(index);
      return;
    }

    if (index == 1) return;

    if (index == 0) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const TaDashboardScreen(),
        ),
      );
      return;
    }

    if (index == 2) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const ProfileScreen(),
        ),
      );
    }
  }

  Future<void> _handleExport(LabReportModel report) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final result = await ReportService.instance.exportReportAsCsv(report);
      if (!mounted) return;

      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: _exportBtnBg,
          duration: const Duration(seconds: 3),
          content: Text(
            'CSV ready & copied (${result.fileName})',
            style: const TextStyle(
              fontFamily: 'Georgia',
              color: _pureWhite,
              fontSize: 12.5,
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _openReviewSheet(LabReportModel report) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _bgParchment,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
        side: BorderSide(color: _cardBorder, width: 1.5),
      ),
      builder: (context) => _ReviewAttendeesSheet(report: report),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasReports = _reports.isNotEmpty;
    final activeReport = hasReports ? _reports[_selectedIndex] : null;
    final previousIndices = List.generate(
      _reports.length,
          (i) => i,
    ).where((i) => i != _selectedIndex).toList();

    return Scaffold(
      backgroundColor: _bgParchment,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(
          child: CircularProgressIndicator(color: _exportBtnBg),
        )
            : SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildScreenHeader(),
              const SizedBox(height: 16),
              if (activeReport != null) ...[
                _buildActiveRecordCard(activeReport),
                const SizedBox(height: 16),
              ],
              if (previousIndices.isNotEmpty)
                _buildPreviousRecordsSection(previousIndices),
            ],
          ),
        ),
      ),
      bottomNavigationBar: TaBottomNav(
        currentIndex: widget.navIndex,
        onTap: _handleBottomNavTap,
      ),
    );
  }

  Widget _buildScreenHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'PARCHMENT REPORTS',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                  letterSpacing: 0.4,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'Historical attendance archives',
                style: TextStyle(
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
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: _cardSurface,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: _cardBorder, width: 1),
          ),
          child: const Text(
            'Read-Only',
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: _inkDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveRecordCard(LabReportModel report) {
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
          _buildCardHeader(report),
          const SizedBox(height: 14),
          _buildSummaryBreakdown(report),
          const SizedBox(height: 14),
          _buildTimingDetails(report),
          const SizedBox(height: 14),
          _buildActionButtons(report),
        ],
      ),
    );
  }

  //header
  Widget _buildCardHeader(LabReportModel report) {
    return Container(
      padding: const EdgeInsets.only(bottom: 8),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _headerDivider, width: 1),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Official Lab Record',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontStyle: FontStyle.italic,
                    fontSize: 12,
                    color: _inkMuted,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  report.labName,
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: _inkDark,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${report.dateLabel} · ${report.floorLabel}',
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: _presentBadgeBg,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: _presentText, width: 1),
            ),
            child: Column(
              children: [
                Text(
                  '${report.attendancePercentage}%',
                  style: const TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _presentText,
                  ),
                ),
                const Text(
                  'Present',
                  style: TextStyle(
                    fontFamily: 'Georgia',
                    fontSize: 10.5,
                    color: _presentText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBreakdown(LabReportModel report) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      decoration: BoxDecoration(
        color: _summaryBoxBg,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: _headerDivider, width: 1),
      ),
      child: Row(
        children: [
          Expanded(
            child: _StatCell(
              label: 'Enrolled',
              value: '${report.enrolledCount}',
              valueColor: _inkDark,
            ),
          ),
          Expanded(
            child: _StatCell(
              label: 'Checked In',
              value: '${report.checkedInCount}',
              valueColor: _presentText,
            ),
          ),
          Expanded(
            child: _StatCell(
              label: 'Absent',
              value: '${report.absentCount}',
              valueColor: _absentText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimingDetails(LabReportModel report) {
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(
        border: Border(
          bottom: BorderSide(color: _headerDivider, width: 1),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'First recorded arrival',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  color: _inkMuted,
                ),
              ),
              Text(
                report.firstArrivalFormatted,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _inkDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Latest recorded arrival',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  color: _inkMuted,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: const BoxDecoration(
                      color: Color(0xFFD93025),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Text(
                    report.latestArrivalFormatted,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _inkDark,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(LabReportModel report) {
    return Row(
      children: [
        Expanded(
          child: SizedBox(
            height: 38,
            child: OutlinedButton.icon(
              onPressed: () => _openReviewSheet(report),
              style: OutlinedButton.styleFrom(
                backgroundColor: _reviewBtnBg,
                foregroundColor: _inkDark,
                side: const BorderSide(color: _cardBorder, width: 1),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              icon: const Icon(Icons.visibility_outlined, size: 16),
              label: const Text(
                'Review',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: SizedBox(
            height: 38,
            child: ElevatedButton.icon(
              onPressed: _isExporting ? null : () => _handleExport(report),
              style: ElevatedButton.styleFrom(
                backgroundColor: _exportBtnBg,
                foregroundColor: _pureWhite,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              icon: _isExporting
                  ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _pureWhite,
                ),
              )
                  : const Icon(Icons.file_upload_outlined, size: 16),
              label: const Text(
                'Export Scroll',
                style: TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviousRecordsSection(List<int> indices) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'PREVIOUS RECORDS',
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 12.5,
            fontWeight: FontWeight.bold,
            color: _inkDark,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: 10),
        for (final idx in indices) ...[
          _buildPreviousRecordTile(_reports[idx], idx),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildPreviousRecordTile(LabReportModel report, int index) {
    return InkWell(
      onTap: () => setState(() => _selectedIndex = index),
      borderRadius: BorderRadius.circular(6),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(
          color: _cardSurface,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: _cardBorder, width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    report.labName,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _inkDark,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${report.dateLabel} · ${report.checkedInCount} / ${report.enrolledCount} present',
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
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _presentBadgeBg,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: _presentText, width: 1),
              ),
              child: Text(
                '${report.attendancePercentage}%',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: _presentText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatCell({
    required this.label,
    required this.value,
    required this.valueColor,
  });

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
            color: Color(0xFF5C422B),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Georgia',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
      ],
    );
  }
}

class _ReviewAttendeesSheet extends StatefulWidget {
  final LabReportModel report;

  const _ReviewAttendeesSheet({required this.report});

  @override
  State<_ReviewAttendeesSheet> createState() => _ReviewAttendeesSheetState();
}

class _ReviewAttendeesSheetState extends State<_ReviewAttendeesSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = widget.report.attendees.where((entry) {
      if (_query.trim().isEmpty) return true;
      final q = _query.toLowerCase();
      return entry.fullName.toLowerCase().contains(q) ||
          entry.universityId.toLowerCase().contains(q);
    }).toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.65,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollController) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF8C6D46),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                widget.report.labName,
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF3A2416),
                ),
              ),
              Text(
                '${widget.report.dateLabel} · ${widget.report.checkedInCount} Checked In (Read-Only)',
                style: const TextStyle(
                  fontFamily: 'Georgia',
                  fontSize: 12,
                  color: Color(0xFF6E5238),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                onChanged: (val) => setState(() => _query = val),
                style: const TextStyle(fontFamily: 'Georgia', fontSize: 13),
                decoration: InputDecoration(
                  hintText: 'Search by name or ID...',
                  prefixIcon: const Icon(Icons.search, size: 18),
                  filled: true,
                  fillColor: const Color(0xFFF3E2BE),
                  contentPadding: const EdgeInsets.symmetric(vertical: 8),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Color(0xFF7D5D3B)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: const BorderSide(color: Color(0xFF7D5D3B)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: ListView.separated(
                  controller: scrollController,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const Divider(
                    height: 1,
                    color: Color(0xFFA8894F),
                  ),
                  itemBuilder: (context, index) {
                    final student = filtered[index];
                    return ListTile(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        student.fullName,
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF3A2416),
                        ),
                      ),
                      subtitle: Text(
                        'ID: ${student.universityId}',
                        style: const TextStyle(
                          fontFamily: 'Georgia',
                          fontSize: 11.5,
                          color: Color(0xFF6E5238),
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (student.isLate)
                            Container(
                              margin: const EdgeInsets.only(right: 8),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF6D6D6),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Late',
                                style: TextStyle(
                                  fontFamily: 'Georgia',
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF8C2D2D),
                                ),
                              ),
                            ),
                          Text(
                            student.formattedTime,
                            style: const TextStyle(
                              fontFamily: 'Georgia',
                              fontSize: 11.5,
                              color: Color(0xFF3A2416),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}