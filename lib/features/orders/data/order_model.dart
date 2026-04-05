import 'package:cloud_firestore/cloud_firestore.dart';

class CafeOrder {
  final String id;
  final String userId;
  final String cafeId;
  final double totalAmount;
  final String status; // 'bekliyor', 'hazırlanıyor', 'tamamlandı'
  final List<dynamic> items; // Sepetteki ürünlerin listesi
  final DateTime? createdAt;

  // YENİ EKLENEN ALANLAR
  final String? baristaNote;
  final String? pickupTime;

  CafeOrder({
    required this.id,
    required this.userId,
    required this.cafeId,
    required this.totalAmount,
    required this.status,
    required this.items,
    this.createdAt,
    this.baristaNote, // YENİ
    this.pickupTime, // YENİ
  });

  factory CafeOrder.fromFirestore(Map<String, dynamic> data, String id) {
    return CafeOrder(
      id: id,
      userId: data['userId'] ?? '',
      cafeId: data['cafeId'] ?? '',
      totalAmount: (data['totalAmount'] ?? 0).toDouble(),
      status: data['status'] ?? 'bekliyor',
      items: data['items'] ?? [],
      createdAt: data['createdAt'] != null
          ? (data['createdAt'] as Timestamp).toDate()
          : null,
      baristaNote: data['baristaNote'], // YENİ: Firebase'den okuma
      pickupTime: data['pickupTime'], // YENİ: Firebase'den okuma
    );
  }
}
