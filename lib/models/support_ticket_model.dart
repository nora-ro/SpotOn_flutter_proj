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

  Map<String, dynamic> toMap() {
    return {
      'ticketId': ticketId,
      'senderId': senderId,
      'senderName': senderName,
      'senderRole': senderRole,
      'subject': subject,
      'message': message,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory SupportTicketModel.fromMap(Map<String, dynamic> map, {String? docId}) {
    final rawDate = map['createdAt'];
    DateTime parsedDate;
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else {
      // في حال كان Firestore Timestamp عند الربط لاحقاً
      parsedDate = DateTime.now();
    }

    return SupportTicketModel(
      ticketId: docId ?? (map['ticketId'] ?? ''),
      senderId: map['senderId'] ?? 'test_user_01',
      senderName: map['senderName'] ?? 'Test Student',
      senderRole: map['senderRole'] ?? 'student',
      subject: map['subject'] ?? '',
      message: map['message'] ?? '',
      status: map['status'] ?? 'open',
      createdAt: parsedDate,
    );
  }
}