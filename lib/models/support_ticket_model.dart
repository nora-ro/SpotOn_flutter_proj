import 'package:cloud_firestore/cloud_firestore.dart';

class SupportTicketModel {
  final String ticketId;
  final String senderId;
  final String senderName;
  final String senderRole; // 'student' | 'ta'
  final String subject;
  final String message;
  final String status; // 'open' | 'resolved'
  final DateTime createdAt;

  const SupportTicketModel({
    required this.ticketId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.subject,
    required this.message,
    this.status = 'open',
    required this.createdAt,
  });

  /// تحويل البيانات للرفع إلى Firestore بصيغة snake_case المعتمدة
  Map<String, dynamic> toFirestoreMap({bool useServerTimestamp = true}) {
    return {
      if (ticketId.isNotEmpty) 'ticket_id': ticketId,
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_role': senderRole,
      'subject': subject.trim(),
      'message': message.trim(),
      'status': status,
      'created_at': useServerTimestamp
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt),
    };
  }

  /// القراءة المباشرة من Firestore مع دعم Timestamp و snake_case
  factory SupportTicketModel.fromFirestoreMap(
      Map<String, dynamic> map, {
        String? docId,
      }) {
    final rawDate = map['created_at'] ?? map['createdAt'];
    DateTime parsedDate;

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      parsedDate = DateTime.now();
    }

    return SupportTicketModel(
      ticketId: (docId ?? map['ticket_id'] ?? map['ticketId'] ?? '').toString(),
      senderId:
      (map['sender_id'] ?? map['senderId'] ?? 'unknown_user').toString(),
      senderName:
      (map['sender_name'] ?? map['senderName'] ?? 'SpotOn User').toString(),
      senderRole:
      (map['sender_role'] ?? map['senderRole'] ?? 'student').toString(),
      subject: (map['subject'] ?? '').toString(),
      message: (map['message'] ?? '').toString(),
      status: (map['status'] ?? 'open').toString(),
      createdAt: parsedDate,
    );
  }
}