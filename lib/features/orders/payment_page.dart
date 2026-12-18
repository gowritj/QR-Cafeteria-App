import '../../core/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/features/orders/order_history_page.dart';
import 'package:scandine/data/repositories/order_repository.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:scandine/data/models/coupon.dart';
import 'package:scandine/data/repositories/coupon_repository.dart';
import 'package:scandine/data/services/pricing_service.dart';

class PaymentPage extends ConsumerStatefulWidget {
  final String tableId;

  const PaymentPage({super.key, required this.tableId});

  @override
  ConsumerState<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends ConsumerState<PaymentPage> {
  String? requestId;
  String paymentMethod = "Pay at counter";
  final TextEditingController couponController = TextEditingController();
  bool isPaying = false;
  bool isApplyingCoupon = false;
  PricingConfig? pricingConfig;
  String? pricingError;
  Coupon? appliedCoupon;
  String? couponMessage;

  int get subtotal => ref
      .read(pricingServiceProvider)
      .subtotalFor(
        ref.read(cartProvider).map((item) => item.price * item.quantity),
      );

  @override
  void initState() {
    super.initState();
    logEvent('checkout_start');
    loadPricingConfig();
  }

  @override
  void dispose() {
    couponController.dispose();
    super.dispose();
  }

  Future<void> loadPricingConfig() async {
    setState(() {
      pricingConfig = null;
      pricingError = null;
    });
    try {
      final config = await ref
          .read(couponRepositoryProvider)
          .getPricingConfig();
      if (!mounted) return;
      setState(() => pricingConfig = config);
    } catch (error) {
      if (!mounted) return;
      setState(() => pricingError = error.toString());
    }
  }

  Future<void> applyCoupon() async {
    final code = couponController.text.trim();
    if (code.isEmpty) {
      setState(() {
        appliedCoupon = null;
        couponMessage = 'Enter a coupon code.';
      });
      return;
    }

    setState(() {
      isApplyingCoupon = true;
      couponMessage = null;
    });
    try {
      final coupon = await ref.read(couponRepositoryProvider).findByCode(code);
      if (coupon == null) {
        throw const CouponValidationException('Coupon code not found.');
      }

      ref
          .read(pricingServiceProvider)
          .validateCoupon(coupon: coupon, subtotal: subtotal);
      if (!mounted) return;
      setState(() {
        appliedCoupon = coupon;
        couponMessage = 'Coupon ${coupon.code} applied.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        appliedCoupon = null;
        couponMessage = error.toString();
      });
    } finally {
      if (mounted) setState(() => isApplyingCoupon = false);
    }
  }

  // ===============================
  // PAYMENT
  // ===============================
  Future<void> payNow() async {
    if (isPaying) return;

    final cartItems = ref.read(cartProvider);
    if (cartItems.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Cart is empty")));
      return;
    }

    if (pricingConfig == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pricing is not available yet.')),
      );
      return;
    }

    setState(() => isPaying = true);

    try {
      final ownerUid = FirebaseAuth.instance.currentUser?.uid;
      if (ownerUid == null) {
        throw StateError('Anonymous customer session is missing.');
      }
      final orderItems = cartItems.map((item) {
        return <String, dynamic>{
          'productId': item.productId,
          'qty': item.quantity,
          'addOns': item.addOns,
          'note': item.note,
        };
      }).toList();
      final pricing = ref
          .read(pricingServiceProvider)
          .calculate(
            lineTotals: cartItems.map((item) => item.price * item.quantity),
            config: pricingConfig!,
            coupon: appliedCoupon,
          );
      if (appliedCoupon != null) {
        ref
            .read(pricingServiceProvider)
            .validateCoupon(coupon: appliedCoupon!, subtotal: pricing.subtotal);
      }

      await ref
          .read(orderRepositoryProvider)
          .createOrder(
            orderId: requestId ??= ref.read(orderRepositoryProvider).newId(),
            tableId: widget.tableId,
            items: orderItems,
            pricing: pricing,
            ownerUid: ownerUid,
            paymentMethod: paymentMethod,
            couponCode: appliedCoupon?.code,
          );

      logEvent('order_placed');
      requestId = null;
      if (!mounted) return;
      ref.read(cartProvider.notifier).clear();

      if (!mounted) return;

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.check_circle, color: Colors.green, size: 70),
              SizedBox(height: 10),
              Text(
                "Order Placed Successfully!",
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderHistoryPage(tableId: widget.tableId),
                  ),
                );
              },
              child: const Text("View Orders"),
            ),
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Order could not be placed: $e")));
    } finally {
      if (mounted) setState(() => isPaying = false);
    }
  }

  // ===============================
  // UI CARD
  // ===============================
  Widget sectionCard({required Widget child}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      child: child,
    );
  }

  // ===============================
  // UI
  // ===============================
  @override
  Widget build(BuildContext context) {
    final cartItems = ref.watch(cartProvider);
    final config = pricingConfig ?? PricingConfig.defaults;
    final pricing = ref
        .read(pricingServiceProvider)
        .calculate(
          lineTotals: cartItems.map((item) => item.price * item.quantity),
          config: config,
          coupon: appliedCoupon,
        );

    return Scaffold(
      appBar: AppBar(title: const Text("Checkout"), elevation: 0.5),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          // ===============================
          // ORDER SUMMARY
          // ===============================
          sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Order Summary",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),

                if (ref.watch(cartProvider).isEmpty)
                  const Text("No items in cart")
                else
                  ...ref
                      .watch(cartProvider)
                      .map(
                        (item) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text("${item.label} x${item.quantity}"),
                              ),
                              Text("₹${item.price * item.quantity}"),
                            ],
                          ),
                        ),
                      ),
              ],
            ),
          ),

          // ===============================
          // TABLE
          // ===============================
          sectionCard(
            child: Text(
              "Table ${widget.tableId}   ·   Allow about 15 minutes",
              style: const TextStyle(fontSize: 16),
            ),
          ),

          // ===============================
          // COUPON
          // ===============================
          sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Apply Coupon",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: couponController,
                  enabled: !isApplyingCoupon && !isPaying,
                  onChanged: (_) {
                    if (appliedCoupon != null) {
                      setState(() {
                        appliedCoupon = null;
                        couponMessage = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    hintText: "Enter coupon code",
                    suffixIcon: TextButton(
                      onPressed: isApplyingCoupon || isPaying
                          ? null
                          : applyCoupon,
                      child: isApplyingCoupon
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text("Apply"),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                if (couponMessage != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    couponMessage!,
                    style: TextStyle(
                      color: appliedCoupon == null ? Colors.red : Colors.green,
                    ),
                  ),
                ],
              ],
            ),
          ),

          // ===============================
          // PAYMENT METHOD
          // ===============================
          sectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Payment Method",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                RadioGroup<String>(
                  groupValue: paymentMethod,
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => paymentMethod = value);
                    }
                  },
                  child: Column(
                    children: [
                      RadioListTile<String>(
                        value: "Pay at counter",
                        title: const Text("Pay at counter"),
                      ),
                      RadioListTile<String>(
                        value: "UPI",
                        title: const Text("UPI (coming soon)"),
                        enabled: false,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ===============================
          // BILL DETAILS
          // ===============================
          sectionCard(
            child: Column(
              children: [
                if (pricingConfig == null)
                  if (pricingError == null)
                    const Padding(
                      padding: EdgeInsets.all(8),
                      child: CircularProgressIndicator(),
                    )
                  else
                    Column(
                      children: [
                        Text(
                          'Unable to load pricing: $pricingError',
                          style: const TextStyle(color: Colors.red),
                        ),
                        TextButton(
                          onPressed: loadPricingConfig,
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                _billRow("Subtotal", pricing.subtotal),
                _billRow(
                  "GST (${pricing.gstPercent.toStringAsFixed(pricing.gstPercent.truncateToDouble() == pricing.gstPercent ? 0 : 2)}%)",
                  pricing.gst,
                ),
                _billRow("Platform fee", pricing.platformFee),
                if (pricing.discount > 0)
                  _billRow("Discount", -pricing.discount, green: true),
                const Divider(),
                _billRow("Total", pricing.total, bold: true),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ===============================
          // PAY BUTTON
          // ===============================
          SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: cartItems.isEmpty || isPaying || pricingConfig == null
                  ? null
                  : payNow,
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Theme.of(context).colorScheme.onPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: isPaying
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text(
                      "Place order",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _billRow(
    String label,
    int amount, {
    bool bold = false,
    bool green = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(fontWeight: bold ? FontWeight.bold : null),
          ),
          Text(
            "₹$amount",
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : null,
              color: green ? Colors.green : null,
            ),
          ),
        ],
      ),
    );
  }
}
