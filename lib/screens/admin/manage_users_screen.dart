import 'dart:async';
import 'package:flutter/material.dart';

import '../../componants/admin_bottom_nav.dart';
import '../../componants/page_header.dart';
import '../../componants/parchment_background.dart';
import '../../componants/user_tile.dart';
import '../../core/app_colors.dart';
import '../../core/app_spacing.dart';
import '../../core/app_text.dart';
import '../../models/user_model.dart';
import '../../services/user_repository.dart';

class ManageUsersScreen extends StatefulWidget {
  final UserRepository repository;
  const ManageUsersScreen({super.key, required this.repository});

  @override
  State<ManageUsersScreen> createState() => _ManageUsersScreenState();
}

class _ManageUsersScreenState extends State<ManageUsersScreen> {
  List<AppUser> _users = [];
  int _count = 0;
  bool _loading = true;
  String? _error;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load([String query = '']) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final users = await widget.repository.getUsers(query: query);
      final count = await widget.repository.getEnrolledCount();
      if (!mounted) return;
      setState(() {
        _users = users.cast<AppUser>();
        _count = count;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load users';
        _loading = false;
      });
    }
  }

  void _onSearch(String q) {
    _debounce?.cancel();
    _debounce = Timer(
        const Duration(milliseconds: 300), () => _load(q));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ParchmentBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                title: 'University Registry',
                subtitle: 'Scholars, TAs & administrators',
                chipLabel: '$_count enrolled',
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.pageHorizontal),
                child: _SearchField(onChanged: _onSearch),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              Expanded(child: _buildList()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AdminBottomNav(
        currentIndex: 2,
        onTap: (index) {
          // Navigation will be connected later.
        },
      ),
    );
  }

  Widget _buildList() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: AppColors.border));
    }
    if (_error != null) {
      return Center(child: Text(_error!, style: AppText.body));
    }
    if (_users.isEmpty) {
      return Center(child: Text('No scholars found', style: AppText.body));
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.pageHorizontal),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(
              color: AppColors.border, width: AppSpacing.cardBorderWidth),
          borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        ),
        child: Column(
          children: [
            for (int i = 0; i < _users.length; i++)
              UserTile(user: _users[i], showDivider: i > 0),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;
  const _SearchField({required this.onChanged});

  @override
  Widget build(BuildContext context) => TextField(
        onChanged: onChanged,
        style: AppText.body,
        cursorColor: AppColors.border,
        decoration: InputDecoration(
          hintText: 'Search name, ID, or role...',
          hintStyle: AppText.body,
          prefixIcon: const Icon(Icons.search, color: AppColors.border),
          filled: true,
          fillColor: AppColors.card,
          contentPadding: const EdgeInsets.symmetric(vertical: 16),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(2),
            borderSide: const BorderSide(color: AppColors.divider),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(2),
            borderSide: const BorderSide(
                color: AppColors.border, width: 1.5),
          ),
        ),
      );
}
