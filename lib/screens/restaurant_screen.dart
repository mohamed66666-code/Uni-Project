import 'package:flutter/material.dart';
import '../models/meal.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../services/restaurant_service.dart';
import '../widgets/api_widgets.dart';

class RestaurantScreen extends StatefulWidget {
  const RestaurantScreen({super.key});

  @override
  State<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends State<RestaurantScreen> {
  final RestaurantService _restaurantService = RestaurantService();
  List<Meal> _meals = [];
  Map<String, dynamic>? _restaurant;
  bool _loading = true;
  bool _ordering = false;
  String? _error;

  int? get _userId => AppState.instance.currentStudent?.userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// GET /restaurants then GET /restaurants/{id}/menu
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final restaurants = await ApiService.getRestaurants() as List;
      if (restaurants.isEmpty) throw ApiException('لا يوجد مطعم مسجل');
      _restaurant = Map<String, dynamic>.from(restaurants.first);
      final menu = await ApiService.getMenu(toInt(_restaurant!['restaurant_id'])) as List;
      _meals = menu
          .where((m) => m['is_available'] == true)
          .map((m) => Meal.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } on ApiException catch (e) {
      _error = '${e.arabic} — يتم عرض منيو تجريبي';
      _restaurant = null;
      _meals = _restaurantService.getAvailableMeals();
    }
    if (mounted) setState(() => _loading = false);
  }

  /// POST /orders
  Future<void> _placeOrder(Meal meal, int quantity) async {
    if (meal.itemId == null || _userId == null) {
      showResultSnack(context, 'هذا منيو تجريبي، شغّل السيرفر وسجّل الدخول للطلب', success: false);
      return;
    }
    setState(() => _ordering = true);
    try {
      final order = await ApiService.createOrder(
        _userId!,
        meal.restaurantId!,
        [{'item_id': meal.itemId!, 'quantity': quantity}],
      );
      if (!mounted) return;
      final code = order['pickup_code'].toString().substring(0, 8).toUpperCase();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('تم تأكيد الطلب ✅', textAlign: TextAlign.center),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$quantity × ${meal.title}'),
              const SizedBox(height: 6),
              Text('الإجمالي: ${toDouble(order['total_amount']).toStringAsFixed(0)} ج.م',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              const Text('كود الاستلام', style: TextStyle(color: Colors.grey, fontSize: 12)),
              Text(code,
                  style: const TextStyle(
                      fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 3, color: Color(0xFF059669))),
              const SizedBox(height: 6),
              Text('رقم الطلب #${order['order_id']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تم'))],
        ),
      );
    } on ApiException catch (e) {
      if (mounted) showResultSnack(context, e.arabic, success: false);
    } finally {
      if (mounted) setState(() => _ordering = false);
    }
  }

  void _bookMeal(Meal meal) {
    int quantity = 1;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Container(
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.restaurant_rounded,
                    color: Color(0xFF15803D),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'وجبة غداء مدعومة للطلاب',
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: quantity > 1 ? () => setSheetState(() => quantity--) : null,
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                      Text('$quantity', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      IconButton(
                        onPressed: quantity < 10 ? () => setSheetState(() => quantity++) : null,
                        icon: const Icon(Icons.add_circle_outline),
                      ),
                    ],
                  ),
                  Text(
                    '${(meal.price * quantity).toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF15803D),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF059669),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _placeOrder(meal, quantity);
                },
                icon: const Icon(Icons.check_circle_outline_rounded),
                label: const Text('تأكيد الطلب واستلام الكود'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
      ),
    );
  }

  String _hhmm(dynamic t) => t == null ? '' : t.toString().substring(0, 5);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('مطعم الجامعة'),
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Restaurant Info Banner
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF065F46), Color(0xFF059669)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(5, 150, 105, 0.25),
                  blurRadius: 14,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.soup_kitchen_rounded,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            _restaurant == null
                                ? 'المطعم مفتوح الآن'
                                : '${_restaurant!['name']} • ${_restaurant!['is_open'] == true ? 'مفتوح' : 'مغلق'}',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const CircleAvatar(radius: 4, backgroundColor: Color(0xFF4ADE80)),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _restaurant == null
                            ? 'مواعيد الصرف اليومي من 12:00 م وحتى 03:30 م بالبطاقة الجامعية الذكية.'
                            : '${_restaurant!['location'] ?? ''} • من ${_hhmm(_restaurant!['opens_at'])} إلى ${_hhmm(_restaurant!['closes_at'])}',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'قائمة الوجبات المتاحة اليوم',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'طازجة يومياً',
                    style: TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_error != null) OfflineBanner(message: _error!, onRetry: _load),
          if (_ordering) const LinearProgressIndicator(),
          const SizedBox(height: 8),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: _meals.length,
              separatorBuilder: (context, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final meal = _meals[index];
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    boxShadow: const [
                      BoxShadow(
                        color: Color.fromRGBO(15, 23, 42, 0.03),
                        blurRadius: 10,
                        offset: Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              meal.title,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              '${meal.price.toStringAsFixed(0)} ج.م',
                              style: const TextStyle(
                                color: Color(0xFF15803D),
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        meal.description,
                        style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.check, size: 14, color: Color(0xFF059669)),
                                const SizedBox(width: 4),
                                Text(
                                  meal.category.isEmpty ? 'وجبة متكاملة العناصر' : meal.category,
                                  style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF059669),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                          onPressed: () => _bookMeal(meal),
                          icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                          label: const Text('حجز الوجبة الآن'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
