import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:yanzee_app/data/models/dashboard_stats.dart';
import 'package:yanzee_app/data/models/seller_models.dart';
import 'package:yanzee_app/data/models/store_order.dart';
import 'package:yanzee_app/data/services/store_order_api_service.dart';
import 'package:yanzee_app/features/seller/widgets/providers/my_shop_provider.dart';
import 'package:yanzee_app/features/seller/widgets/providers/seller_products_provider.dart';

const _monthNames = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Orders are read 100 at a time, newest first. The dashboard uses at most
/// the latest [_maxOrders] orders of the shop.
const _pageSize = 100;
const _maxOrders = 1000;

Future<List<StoreOrderRow>> _loadOrders(
  StoreOrderApiService api,
  String storeId,
) async {
  final all = <StoreOrderRow>[];
  var page = 1;
  while (all.length < _maxOrders) {
    final p = await api.getOrders(storeId, page: page, limit: _pageSize);
    all.addAll(p.orders);
    if (page >= p.totalPages) break;
    page++;
  }
  return all;
}

/// An order that still counts: not cancelled and not returned.
bool _isLive(StoreOrderRow o) =>
    o.status != StoreOrderStatus.cancelled &&
    o.status != StoreOrderStatus.returned;

String _monthKey(DateTime d) => '${d.year}-${d.month}';

final sellerDashboardProvider =
    FutureProvider.autoDispose<DashboardStats>((ref) async {
  // Both reload when the selected shop changes.
  final products = await ref.watch(sellerProductsProvider.future);
  final shop = await ref.watch(myShopProvider.future);
  final api = ref.watch(storeOrderApiServiceProvider);
  final storeId = shop?.id;

  final orders = storeId == null
      ? const <StoreOrderRow>[]
      : await _loadOrders(api, storeId);

  final live = orders.where(_isLive).toList();
  final paid =
      live.where((o) => o.paymentStatus == StorePaymentStatus.paid).toList();

  final awaitingAction = live
      .where(
        (o) =>
            o.status == StoreOrderStatus.pending ||
            o.status == StoreOrderStatus.processing,
      )
      .length;

  final totalRevenue = paid.fold<double>(0, (sum, o) => sum + o.total);
  final avgOrderValue = paid.isEmpty ? 0.0 : totalRevenue / paid.length;

  // Revenue and order count per calendar month, for the last 9 months.
  final now = DateTime.now();
  final months = List.generate(
    9,
    (i) => DateTime(now.year, now.month - (8 - i)),
  );
  final revenueByMonth = {for (final m in months) _monthKey(m): 0.0};
  final ordersByMonth = {for (final m in months) _monthKey(m): 0.0};

  for (final o in live) {
    final key = _monthKey((o.createdAt ?? now).toLocal());
    if (!ordersByMonth.containsKey(key)) continue;
    ordersByMonth[key] = ordersByMonth[key]! + 1;
    if (o.paymentStatus == StorePaymentStatus.paid) {
      revenueByMonth[key] = revenueByMonth[key]! + o.total;
    }
  }

  // Month over month: the last month against the one before it.
  final revenueValues = [for (final m in months) revenueByMonth[_monthKey(m)]!];
  final previous = revenueValues[revenueValues.length - 2];
  final momPercent = previous > 0
      ? ((revenueValues.last - previous) / previous) * 100
      : 0.0;

  // The 4 newest orders, with the first product of each for the preview card.
  final newest = [...live]..sort(
      (a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)),
    );

  Future<SellerOrder> toSellerOrder(StoreOrderRow r) async {
    var name = 'Order #${r.orderNumber}';
    var image = '';
    if (storeId != null) {
      try {
        final detail = await api.getOrder(storeId, r.id);
        final items = detail.summary.items;
        if (items.isNotEmpty) {
          name = items.length > 1
              ? '${items.first.name} +${items.length - 1} more'
              : items.first.name;
          image = items.first.image ?? '';
        }
      } catch (_) {
        // Keep "Order #1034": the preview still works without the details.
      }
    }
    return SellerOrder(
      id: r.id,
      customerName: r.customerName,
      date: (r.createdAt ?? now).toLocal(),
      itemCount: r.totalQuantity,
      total: r.total,
      status: r.status, // PENDING, PROCESSING, DELIVERED ...
      productName: name,
      productImageUrl: image,
      paymentMethod: prettyEnum(r.paymentMethod),
    );
  }

  final recentOrders = await Future.wait(newest.take(4).map(toSellerOrder));

  return DashboardStats(
    totalRevenue: totalRevenue,
    revenueMoMPercent: double.parse(momPercent.toStringAsFixed(1)),
    totalOrders: live.length,
    ordersAwaitingAction: awaitingAction,
    totalProducts: products.length,
    activeProducts: products.where((p) => p.isActive).length,
    avgOrderValue: avgOrderValue,
    revenueTrend: [
      for (final m in months)
        MonthlyPoint(_monthNames[m.month - 1], revenueByMonth[_monthKey(m)]!),
    ],
    monthlyOrders: [
      for (final m in months)
        MonthlyPoint(_monthNames[m.month - 1], ordersByMonth[_monthKey(m)]!),
    ],
    recentOrders: recentOrders,
  );
});