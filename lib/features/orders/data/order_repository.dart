import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import 'order_model.dart';

// 1. Giriş yapan yöneticinin KAFE ID'sini bulan provider
final myCafeIdProvider = StreamProvider<String?>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('cafes')
      .where('ownerId', isEqualTo: user.uid)
      .limit(1)
      .snapshots()
      .map((snapshot) {
        if (snapshot.docs.isEmpty) return null;
        return snapshot.docs.first.id;
      });
});

// 2. KAFENİN ANLIK DURUMUNU (Fırsat var mı?) DİNLEYEN YENİ PROVIDER
final myCafeDetailsProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final cafeId = ref.watch(myCafeIdProvider).value;
  if (cafeId == null) return Stream.value(null);

  return FirebaseFirestore.instance
      .collection('cafes')
      .doc(cafeId)
      .snapshots()
      .map((snap) => snap.data());
});

// 3. Siparişleri dinleyen provider (Değişmedi)
final cafeOrdersProvider = StreamProvider<List<CafeOrder>>((ref) {
  final cafeId = ref.watch(myCafeIdProvider).value;
  if (cafeId == null) return Stream.value([]);

  return FirebaseFirestore.instance
      .collection('orders')
      .where('cafeId', isEqualTo: cafeId)
      .snapshots()
      .map((snapshot) {
        final list = snapshot.docs
            .map((doc) => CafeOrder.fromFirestore(doc.data(), doc.id))
            .toList();
        list.sort(
          (a, b) => (b.createdAt ?? DateTime.now()).compareTo(
            a.createdAt ?? DateTime.now(),
          ),
        );
        return list;
      });
});

// 4. Veritabanı İşlemleri Servisi
class OrderService {
  static Future<void> updateStatus(String orderId, String newStatus) async {
    await FirebaseFirestore.instance.collection('orders').doc(orderId).update({
      'status': newStatus,
    });
  }
}

// 5. FIRSAT YÖNETİM SERVİSİ
class CafeManagementService {
  static Future<void> startFlashSale(
    String cafeId,
    double discountRate,
    int durationMinutes,
  ) async {
    final endTime = DateTime.now().add(Duration(minutes: durationMinutes));
    await FirebaseFirestore.instance.collection('cafes').doc(cafeId).update({
      'hasActiveOffer': true,
      'offerDiscountRate': discountRate,
      'offerEndTime': Timestamp.fromDate(endTime),
    });
  }

  static Future<void> stopFlashSale(String cafeId) async {
    await FirebaseFirestore.instance.collection('cafes').doc(cafeId).update({
      'hasActiveOffer': false,
      'offerDiscountRate': FieldValue.delete(),
      'offerEndTime': FieldValue.delete(),
    });
  }
}
