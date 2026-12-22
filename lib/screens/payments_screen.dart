import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_state.dart';
import '../widgets/api_widgets.dart';

class PaymentItem {
  final String title;
  final String invoiceNumber;
  final double amount;
  final String dueDate;
  final bool isPaid;
  final int? feeId; // student_fees.fee_id in the database
  final double paidAmount;
  final String status; // paid | partial | overdue | unpaid

  PaymentItem({
    required this.title,
    required this.invoiceNumber,
    required this.amount,
    required this.dueDate,
    required this.isPaid,
    this.feeId,
    double? paidAmount,
    String? status,
  })  : paidAmount = paidAmount ?? (isPaid ? amount : 0),
        status = status ?? (isPaid ? 'paid' : 'unpaid');

  double get remaining => amount - paidAmount;
}

const _feeTypeAr = {
  'Tuition': 'المصروفات الدراسية',
  'Housing': 'رسوم السكن الجامعي',
  'Lab Fees': 'رسوم المعامل',
};
const _statusAr = {
  'paid': 'مدفوع',
  'partial': 'مدفوع جزئياً',
  'overdue': 'متأخر السداد',
  'unpaid': 'مستحق السداد',
};

class PaymentsScreen extends StatefulWidget {
  const PaymentsScreen({super.key});

  @override
  State<PaymentsScreen> createState() => _PaymentsScreenState();
}

class _PaymentsScreenState extends State<PaymentsScreen> {
  int _selectedFilter = 0; // 0: الكل, 1: مسدد, 2: مستحق
  List<PaymentItem> _payments = [];
  bool _loading = true;
  bool _paying = false;
  String? _error;
  String _method = 'card';

  int? get _userId => AppState.instance.currentStudent?.userId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// GET /students/{id}/fees  (view v_fee_status)
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      if (_userId == null) throw ApiException('سجّل الدخول لعرض رسومك');
      final rows = await ApiService.getFees(_userId!) as List;
      _payments = rows.map((r) {
        final type = (r['fee_type'] ?? '').toString();
        return PaymentItem(
          feeId: toInt(r['fee_id']),
          title: _feeTypeAr[type] ?? type,
          invoiceNumber: 'INV-${r['fee_id'].toString().padLeft(4, '0')}',
          amount: toDouble(r['amount']),
          paidAmount: toDouble(r['paid_amount']),
          dueDate: formatArDate(r['due_date'], withDay: false),
          isPaid: r['payment_status'] == 'paid',
          status: (r['payment_status'] ?? 'unpaid').toString(),
        );
      }).toList();
    } on ApiException catch (e) {
      _error = '${e.arabic} — يتم عرض فواتير تجريبية';
      _payments = _demoPayments;
    }
    if (mounted) setState(() => _loading = false);
  }

  /// POST /payments
  Future<void> _confirmPayment(PaymentItem item) async {
    if (item.feeId == null) {
      showResultSnack(context, 'هذه فاتورة تجريبية، شغّل السيرفر للسداد الفعلي', success: false);
      return;
    }
    setState(() => _paying = true);
    try {
      final res = await ApiService.pay(item.feeId!, item.remaining, method: _method);
      if (!mounted) return;
      showResultSnack(context, 'تم السداد بنجاح! رقم العملية: ${res['transaction_ref']}');
      await _load();
    } on ApiException catch (e) {
      if (mounted) showResultSnack(context, e.arabic, success: false);
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  static final List<PaymentItem> _demoPayments = [
    PaymentItem(
      title: 'مصروفات الفصل الدراسي الأول 2026/2027',
      invoiceNumber: 'INV-2026-001',
      amount: 1750.0,
      dueDate: '15 أكتوبر 2026',
      isPaid: true,
    ),
    PaymentItem(
      title: 'رسوم المنصة الإلكترونية والكتاب الجامعي',
      invoiceNumber: 'INV-2026-002',
      amount: 450.0,
      dueDate: '01 نوفمبر 2026',
      isPaid: true,
    ),
    PaymentItem(
      title: 'مصروفات الفصل الدراسي الثاني 2026/2027',
      invoiceNumber: 'INV-2027-010',
      amount: 1750.0,
      dueDate: '15 فبراير 2027',
      isPaid: false,
    ),
    PaymentItem(
      title: 'رسوم الأنشطة والتكافل الطلابي',
      invoiceNumber: 'INV-2027-011',
      amount: 120.0,
      dueDate: '01 مارس 2027',
      isPaid: false,
    ),
  ];

  void _payItem(PaymentItem item, int index) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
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
            const Text(
              'بوابة الدفع الإلكتروني المعتمدة',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'سداد رسوم: ${item.title}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('إجمالي القيمة المطلوب سدادها:'),
                  Text(
                    '${item.remaining.toStringAsFixed(0)} ج.م',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF3730A3),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'اختر وسيلة الدفع المفضلة:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 10),
            StatefulBuilder(
              builder: (context, setSheetState) => Row(
                children: [
                  _buildPaymentMethodOption(Icons.credit_card, 'بطاقة بنكية / ميزة', _method == 'card',
                      () => setSheetState(() => _method = 'card')),
                  const SizedBox(width: 10),
                  _buildPaymentMethodOption(Icons.account_balance_wallet_outlined, 'المحفظة', _method == 'wallet',
                      () => setSheetState(() => _method = 'wallet')),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3730A3),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _confirmPayment(item);
                },
                icon: const Icon(Icons.lock_rounded, size: 18),
                label: const Text('تأكيد الدفع الآمن الآن'),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentMethodOption(IconData icon, String name, bool isSelected, VoidCallback onTap) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEEF2FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF4F46E5) : const Color(0xFFCBD5E1),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected ? const Color(0xFF4F46E5) : Colors.grey,
            ),
            const SizedBox(width: 6),
            Text(
              name,
              style: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? const Color(0xFF4F46E5) : Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final paidTotal = _payments.fold<double>(0, (sum, p) => sum + p.paidAmount);
    final dueTotal = _payments.fold<double>(0, (sum, p) => sum + p.remaining);

    final filteredPayments = _payments.where((p) {
      if (_selectedFilter == 1) return p.isPaid;
      if (_selectedFilter == 2) return !p.isPaid;
      return true;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text('المصروفات والرسوم'),
        backgroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Student Wallet Virtual Card
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0F172A), Color(0xFF1E293B), Color(0xFF334155)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: const [
                BoxShadow(
                  color: Color.fromRGBO(15, 23, 42, 0.25),
                  blurRadius: 18,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'المحفظة الجامعية الذكية',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'جامعة دمنهور',
                        style: TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'إجمالي المسدد',
                          style: TextStyle(color: Colors.white60, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${paidTotal.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF4ADE80),
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'المستحق الحالي',
                          style: TextStyle(color: Colors.white60, fontSize: 11),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${dueTotal.toStringAsFixed(0)} ج.م',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFFB7185),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Filters
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                _buildFilterChoice(0, 'الكل (${_payments.length})'),
                const SizedBox(width: 8),
                _buildFilterChoice(1, 'مدفوع'),
                const SizedBox(width: 8),
                _buildFilterChoice(2, 'مستحق'),
              ],
            ),
          ),
          const SizedBox(height: 4),
          if (_error != null) OfflineBanner(message: _error!, onRetry: _load),
          if (_paying) const LinearProgressIndicator(),
          const SizedBox(height: 8),

          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: filteredPayments.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final payment = filteredPayments[index];
                return Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            payment.invoiceNumber,
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: payment.isPaid
                                  ? const Color(0xFFDCFCE7)
                                  : const Color(0xFFFEF3C7),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  payment.isPaid
                                      ? Icons.check_circle_rounded
                                      : Icons.pending_actions_rounded,
                                  size: 14,
                                  color: payment.isPaid
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFFB45309),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _statusAr[payment.status] ?? payment.status,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: payment.isPaid
                                        ? const Color(0xFF15803D)
                                        : const Color(0xFFB45309),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        payment.title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              'تاريخ الاستحقاق: ${payment.dueDate}',
                              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                            ),
                          ),
                          Text(
                            payment.status == 'partial'
                                ? 'متبقي ${payment.remaining.toStringAsFixed(0)} من ${payment.amount.toStringAsFixed(0)} ج.م'
                                : '${payment.amount.toStringAsFixed(0)} ج.م',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF3730A3),
                            ),
                          ),
                        ],
                      ),
                      if (!payment.isPaid) ...[
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3730A3),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            onPressed: _paying ? null : () => _payItem(payment, _payments.indexOf(payment)),
                            icon: const Icon(Icons.payment_rounded, size: 18),
                            label: const Text('سداد الفاتورة الآن'),
                          ),
                        ),
                      ],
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

  Widget _buildFilterChoice(int index, String label) {
    final isSelected = _selectedFilter == index;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => setState(() => _selectedFilter = index),
      selectedColor: const Color(0xFF0F172A),
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : const Color(0xFF475569),
        fontSize: 12,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
      side: BorderSide(
        color: isSelected ? const Color(0xFF0F172A) : const Color(0xFFCBD5E1),
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }
}
