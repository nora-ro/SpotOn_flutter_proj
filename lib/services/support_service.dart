import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/support_ticket_model.dart';

class SupportService {
  SupportService._();
  static final SupportService instance = SupportService._();

  static const String _storageKey = 'local_support_tickets';

  // Stream لحظي لمحاكاة Firestore StreamBuilder في شاشة الأدمن
  final StreamController<List<SupportTicketModel>> _ticketsController =
  StreamController<List<SupportTicketModel>>.broadcast();

  List<SupportTicketModel> _cachedTickets = [];

  /// إرسال تذكرة دعم جديدة
  Future<void> submitTicket({
    required String subject,
    required String message,
    String? senderId,
    String? senderName,
    String? senderRole,
  }) async {
    //  بيانات المستخدمين لم تُربط بعد، نستخدم قيماً افتراضية للاختبار
    final ticket = SupportTicketModel(
      ticketId: DateTime.now().millisecondsSinceEpoch.toString(),
      senderId: senderId ?? 'temp_user_001',
      senderName: senderName ?? 'Nora (Test User)',
      senderRole: senderRole ?? 'student',
      subject: subject.trim(),
      message: message.trim(),
      status: 'open',
      createdAt: DateTime.now(),
    );

    // 1. الحفظ المحلي المؤقت (يعمل بدون إنترنت وبدون إعداد Firebase)
    await _loadInitialIfNeeded();
    _cachedTickets.insert(0, ticket);
    await _saveToLocal();
    _ticketsController.add(List.unmodifiable(_cachedTickets));

    debugPrint('Ticket Saved: ${ticket.toMap()}');

    // 2. عند تفعيل Firebase Firestore،  هذا السطر:
    // final docRef = FirebaseFirestore.instance.collection('support_tickets').doc();
    // await docRef.set({...ticket.toMap(), 'ticketId': docRef.id, 'createdAt': FieldValue.serverTimestamp()});
  }

  /// جلب التذاكر بشكل لحظي لشاشة الأدمن
  Stream<List<SupportTicketModel>> watchTickets() async* {
    await _loadInitialIfNeeded();
    yield List.unmodifiable(_cachedTickets);
    yield* _ticketsController.stream;
  }

  /// تحديث حالة التذكرة من قِبل الأدمن ('open' -> 'resolved')
  Future<void> markAsResolved(String ticketId) async {
    await _loadInitialIfNeeded();
    _cachedTickets = _cachedTickets.map((t) {
      if (t.ticketId == ticketId) {
        return SupportTicketModel(
          ticketId: t.ticketId,
          senderId: t.senderId,
          senderName: t.senderName,
          senderRole: t.senderRole,
          subject: t.subject,
          message: t.message,
          status: 'resolved',
          createdAt: t.createdAt,
        );
      }
      return t;
    }).toList();

    await _saveToLocal();
    _ticketsController.add(List.unmodifiable(_cachedTickets));
  }

  Future<void> _loadInitialIfNeeded() async {
    if (_cachedTickets.isNotEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey) ?? [];
    _cachedTickets = rawList
        .map((item) => SupportTicketModel.fromMap(jsonDecode(item)))
        .toList();
  }

  Future<void> _saveToLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = _cachedTickets.map((t) => jsonEncode(t.toMap())).toList();
    await prefs.setStringList(_storageKey, encoded);
  }
}