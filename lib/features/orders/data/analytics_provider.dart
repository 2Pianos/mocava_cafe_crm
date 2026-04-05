import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'order_repository.dart';

class AnalyticsData {
  final double todaysRevenue;
  final double weeklyRevenue;
  final int todaysOrderCount;
  final List<MapEntry<String, int>> topSellingItems;
  final List<double> dailyRevenue; // YENİ: Son 7 günün cirolarını tutan liste

  AnalyticsData({
    required this.todaysRevenue,
    required this.weeklyRevenue,
    required this.todaysOrderCount,
    required this.topSellingItems,
    required this.dailyRevenue,
  });
}

final analyticsProvider = Provider<AnalyticsData>((ref) {
  final orders = ref.watch(cafeOrdersProvider).value ?? [];

  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);

  double todayRev = 0;
  double weekRev = 0;
  int todayCount = 0;
  Map<String, int> itemCounts = {};

  // YENİ: Son 7 günün cirosunu tutacağımız 7 elemanlı liste.
  // İndeks 6 = Bugün, İndeks 5 = Dün ... İndeks 0 = 6 gün önce
  List<double> dailyRev = List.filled(7, 0.0);

  for (var order in orders) {
    if (order.status != 'tamamlandı') continue;

    final orderDate = order.createdAt ?? now;
    final orderDay = DateTime(orderDate.year, orderDate.month, orderDate.day);

    // Sipariş bugünden kaç gün önce verilmiş? (0 = Bugün, 1 = Dün vb.)
    final diff = todayStart.difference(orderDay).inDays;

    // Eğer sipariş son 7 gün içindeyse grafiğe ve haftalık ciroya ekle
    if (diff >= 0 && diff < 7) {
      dailyRev[6 - diff] += order.totalAmount;
      weekRev += order.totalAmount;
    }

    // Eğer sipariş bugünse, günlük raporlara ekle
    if (diff == 0) {
      todayRev += order.totalAmount;
      todayCount++;
    }

    // En çok satanları hesapla
    for (var item in order.items) {
      final name = item['name'] as String? ?? 'Bilinmeyen';
      final qty = item['quantity'] as int? ?? 1;
      itemCounts[name] = (itemCounts[name] ?? 0) + qty;
    }
  }

  final sortedItems = itemCounts.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));
  final topItems = sortedItems.take(3).toList();

  return AnalyticsData(
    todaysRevenue: todayRev,
    weeklyRevenue: weekRev,
    todaysOrderCount: todayCount,
    topSellingItems: topItems,
    dailyRevenue: dailyRev, // Gerçek grafiği UI'a fırlatıyoruz!
  );
});
