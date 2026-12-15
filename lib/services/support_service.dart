import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/support_ticket_model.dart';

class SupportService {
  SupportService._();

  static final SupportService instance = SupportService._();
  CollectionReference<Map<String, dynamic>> get _ticketsRef {
    return FirebaseFirestore.instance.collection('support_tickets');
  }




  Future<String> submitTicket({
    required String senderId,
    required String senderName,
    required String senderRole,
    required String subject,
    required String message,
  }) async {
    final docRef = _ticketsRef.doc();
    final ticket = SupportTicketModel(
      ticketId: docRef.id,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      subject: subject,
      message: message,
      status: 'open',
      createdAt: DateTime.now(),
    );

    await docRef.set(ticket.toFirestoreMap(useServerTimestamp: true));
    return docRef.id;
  }

  Stream<List<SupportTicketModel>> watchUserTickets(String senderId) {
    return _ticketsRef
        .where('sender_id', isEqualTo: senderId)
        .snapshots()
        .map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => SupportTicketModel.fromFirestoreMap(
          doc.data(),
          docId: doc.id,
        ),
      )
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Stream<List<SupportTicketModel>> watchAllTickets() {
    return _ticketsRef.snapshots().map((snapshot) {
      final list = snapshot.docs
          .map(
            (doc) => SupportTicketModel.fromFirestoreMap(
          doc.data(),
          docId: doc.id,
        ),
      )
          .toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<void> updateTicketStatus({
    required String ticketId,
    required String newStatus,
  }) async {
    await _ticketsRef.doc(ticketId).update({
      'status': newStatus,
      'updated_at': FieldValue.serverTimestamp(),
    });
  }
}