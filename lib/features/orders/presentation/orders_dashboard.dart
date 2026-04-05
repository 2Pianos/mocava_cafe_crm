import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../data/order_repository.dart';
import '../../auth/data/auth_repository.dart';
import '../data/order_model.dart';
import 'analytics_screen.dart';
import '../../../core/widgets/countdown_timer.dart';

class OrdersDashboard extends ConsumerWidget {
  const OrdersDashboard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cafeIdAsync = ref.watch(myCafeIdProvider);
    final ordersAsync = ref.watch(cafeOrdersProvider);
    final cafeDetailsAsync = ref.watch(myCafeDetailsProvider);

    final screenWidth = MediaQuery.of(context).size.width;
    final isWideScreen = screenWidth > 800;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          'Caferya CRM - Yönetim',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            tooltip: 'İşletme Raporu',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const AnalyticsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authRepositoryProvider).signOut(),
          ),
        ],
      ),
      body: cafeIdAsync.when(
        data: (cafeId) {
          if (cafeId == null) {
            return const Center(child: Text('Kafe bağlantısı bulunamadı.'));
          }

          return Column(
            children: [
              // --- YENİ: GERİ SAYIM SAYACLI FIRSAT PANELİ ---
              cafeDetailsAsync.when(
                data: (cafeData) {
                  if (cafeData == null) return const SizedBox.shrink();

                  final hasOffer = cafeData['hasActiveOffer'] == true;
                  final Timestamp? endTimeTS = cafeData['offerEndTime'];
                  final bool isExpired =
                      endTimeTS != null &&
                      endTimeTS.toDate().isBefore(DateTime.now());
                  final isActive = hasOffer && !isExpired;

                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 400),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.all(16),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: isActive
                            ? [Colors.deepOrange, Colors.orangeAccent]
                            : [Colors.white, Colors.white],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: isActive
                              ? Colors.deepOrange.withOpacity(0.3)
                              : Colors.black12,
                          blurRadius: 15,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    isActive
                                        ? Icons.local_fire_department
                                        : Icons.bolt,
                                    color: isActive
                                        ? Colors.white
                                        : Colors.teal,
                                    size: 28,
                                  ),
                                  const SizedBox(width: 8),
                                  // YENİ: SAYAÇ VEYA NORMAL YAZI
                                  if (isActive && endTimeTS != null)
                                    Row(
                                      children: [
                                        const Text(
                                          'Fırsat Bitiyor: ',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                        CountdownTimer(
                                          endTime: endTimeTS.toDate(),
                                          textStyle: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                            letterSpacing: 1.5,
                                          ),
                                        ),
                                      ],
                                    )
                                  else
                                    const Text(
                                      'Dükkan Sakin mi?',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isActive
                                    ? 'Müşterilerin uygulamasında sayaç aktif çalışıyor.'
                                    : 'Hemen 1 saatlik %25 Flaş İndirim başlat.',
                                style: TextStyle(
                                  color: isActive
                                      ? Colors.white70
                                      : Colors.grey[600],
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isActive
                                ? Colors.white
                                : Colors.deepOrange,
                            foregroundColor: isActive
                                ? Colors.deepOrange
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 16,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: isActive ? 0 : 4,
                          ),
                          onPressed: () {
                            if (isActive) {
                              CafeManagementService.stopFlashSale(cafeId);
                            } else {
                              CafeManagementService.startFlashSale(
                                cafeId,
                                0.25,
                                60,
                              );
                            }
                          },
                          child: Text(
                            isActive ? 'Fırsatı Bitir' : 'Fırsat Başlat',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
                loading: () =>
                    const LinearProgressIndicator(color: Colors.teal),
                error: (_, __) => const SizedBox.shrink(),
              ),

              // --- MEVCUT SİPARİŞLER LİSTESİ ---
              Expanded(
                child: ordersAsync.when(
                  data: (orders) {
                    final activeOrders = orders
                        .where((o) => o.status != 'tamamlandı')
                        .toList();
                    if (activeOrders.isEmpty) {
                      return const Center(
                        child: Text(
                          'Şu an aktif sipariş yok...',
                          style: TextStyle(color: Colors.grey),
                        ),
                      );
                    }

                    if (isWideScreen) {
                      return GridView.builder(
                        padding: const EdgeInsets.all(16),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              crossAxisSpacing: 16,
                              mainAxisSpacing: 16,
                              childAspectRatio: 0.85,
                            ),
                        itemCount: activeOrders.length,
                        itemBuilder: (context, index) =>
                            OrderCard(order: activeOrders[index]),
                      );
                    } else {
                      return ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: activeOrders.length,
                        itemBuilder: (context, index) => Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: OrderCard(order: activeOrders[index]),
                        ),
                      );
                    }
                  },
                  loading: () => const Center(
                    child: CircularProgressIndicator(color: Colors.teal),
                  ),
                  error: (err, _) => Center(child: Text('Hata: $err')),
                ),
              ),
            ],
          );
        },
        loading: () =>
            const Center(child: CircularProgressIndicator(color: Colors.teal)),
        error: (err, _) => Center(child: Text('Hata: $err')),
      ),
    );
  }
}

// Sipariş Kartı (Değiştirilen Kısım)
class OrderCard extends StatelessWidget {
  final CafeOrder order;
  const OrderCard({super.key, required this.order});

  @override
  Widget build(BuildContext context) {
    final isWaiting = order.status == 'bekliyor';
    return Card(
      elevation: 4,
      shadowColor: Colors.teal.withOpacity(0.1),
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: isWaiting
                        ? Colors.deepOrange.withOpacity(0.1)
                        : Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isWaiting ? 'Yeni Sipariş' : 'Hazırlanıyor',
                    style: TextStyle(
                      color: isWaiting ? Colors.deepOrange : Colors.blue[800],
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                Text(
                  '${order.totalAmount.toStringAsFixed(2)} ₺',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.teal,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            Expanded(
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: order.items.length,
                itemBuilder: (context, i) {
                  final item = order.items[i];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${item['quantity']}x',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            item['name'] ?? 'Ürün',
                            style: const TextStyle(fontSize: 14),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // --- YENİ EKLENEN KISIM: BARİSTA NOTU VE ZAMAN BLOĞU ---
            if ((order.pickupTime != null && order.pickupTime!.isNotEmpty) ||
                (order.baristaNote != null && order.baristaNote!.isNotEmpty))
              Container(
                margin: const EdgeInsets.only(top: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50, // Dikkat çekici soft sarı
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.amber.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Teslim Zamanı
                    if (order.pickupTime != null &&
                        order.pickupTime!.isNotEmpty)
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time_rounded,
                            size: 16,
                            color: Colors.deepOrange,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Teslim: ${order.pickupTime}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              color: Colors.deepOrange,
                            ),
                          ),
                        ],
                      ),

                    // Araya boşluk (Eğer ikisi de varsa)
                    if (order.pickupTime != null &&
                        order.pickupTime!.isNotEmpty &&
                        order.baristaNote != null &&
                        order.baristaNote!.isNotEmpty)
                      const SizedBox(height: 8),

                    // Barista Notu
                    if (order.baristaNote != null &&
                        order.baristaNote!.isNotEmpty)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.edit_note_rounded,
                            size: 16,
                            color: Colors.brown,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Not: "${order.baristaNote}"',
                              style: const TextStyle(
                                fontStyle: FontStyle.italic,
                                fontSize: 13,
                                color: Colors.brown,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

            // --- YENİ KISIM BİTİŞİ ---
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: isWaiting ? Colors.teal : Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                onPressed: () => OrderService.updateStatus(
                  order.id,
                  isWaiting ? 'hazırlanıyor' : 'tamamlandı',
                ),
                child: Text(
                  isWaiting ? 'Onayla & Hazırla' : 'Teslim Et',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
