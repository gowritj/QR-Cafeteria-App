import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/product_repository.dart';
import '../cart/cart_notifier.dart';
import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

typedef Doc = DocumentReference<Map<String, dynamic>>;
Future<void> runAction(BuildContext c, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (c.mounted) {
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(content: Text('Could not complete this action. $e')),
      );
    }
  }
}

class OrderBoard extends StatefulWidget {
  final bool kitchen;
  final String? id;
  const OrderBoard({super.key, this.kitchen = false, this.id});
  @override
  State<OrderBoard> createState() => _Board();
}

class _Board extends State<OrderBoard> {
  String filter = 'Active', query = '';
  late final Timer clock;
  late Stream<QuerySnapshot<Map<String, dynamic>>> feed;
  int limit = 25;
  DateTime day = DateUtils.dateOnly(DateTime.now());
  bool initialized = false;
  void load() {
    Query<Map<String, dynamic>> q = FirebaseFirestore.instance.collection(
      'orders',
    );
    if (widget.id != null) {
      q = q.where(FieldPath.documentId, isEqualTo: widget.id);
    }
    if (widget.kitchen) {
      q = q
          .where('timestamp', isGreaterThanOrEqualTo: day)
          .orderBy('timestamp');
    } else {
      q = q
          .where('ownerUid', isEqualTo: FirebaseAuth.instance.currentUser!.uid)
          .orderBy('timestamp', descending: true)
          .limit(limit);
    }
    feed = q.snapshots().map((s) {
      if (widget.kitchen &&
          initialized &&
          s.docChanges.any(
            (d) =>
                d.type == DocumentChangeType.added &&
                d.doc.get('status') == 'Pending',
          )) {
        SystemSound.play(SystemSoundType.alert);
        HapticFeedback.heavyImpact();
      }
      initialized = true;
      return s;
    });
  }

  @override
  void initState() {
    super.initState();
    load();
    clock = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() {
        if (!DateUtils.isSameDay(day, DateTime.now())) {
          day = DateUtils.dateOnly(DateTime.now());
          load();
        }
      }),
    );
  }

  @override
  void dispose() {
    clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.kitchen ? 'Kitchen' : 'My orders')),
    body: StreamBuilder(
      stream: feed,
      builder: (c, s) {
        if (s.hasError) {
          return Center(
            child: TextButton(
              onPressed: () => setState(load),
              child: const Text('Orders unavailable • Retry'),
            ),
          );
        }
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final docs = s.data!.docs.where((d) {
          final m = d.data();
          return !widget.kitchen ||
              ((filter == 'All' ||
                      filter == m['status'] ||
                      filter == 'Active' &&
                          !['Cancelled', 'Served'].contains(m['status'])) &&
                  "${m['tableId'] ?? m['table']} ${m['tokenNumber']}"
                      .toLowerCase()
                      .contains(query));
        }).toList();
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (s.data!.metadata.isFromCache)
              const Text('Cached orders • Waiting for connection'),
            if (widget.kitchen) ...[
              const Requests(),
              TextField(
                onChanged: (v) => setState(() => query = v.toLowerCase()),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Table or token',
                ),
              ),
              Wrap(
                spacing: 6,
                children: [
                  for (final f in [
                    'Active',
                    'Pending',
                    'Preparing',
                    'Ready',
                    'All',
                  ])
                    ChoiceChip(
                      label: Text(f),
                      selected: f == filter,
                      onSelected: (_) => setState(() => filter = f),
                    ),
                ],
              ),
            ],
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('No orders here yet')),
              ),
            for (final d in docs)
              Ticket(key: ValueKey(d.id), doc: d, kitchen: widget.kitchen),
            if (!widget.kitchen && docs.length == limit)
              TextButton(
                onPressed: () => setState(() {
                  limit += 25;
                  load();
                }),
                child: const Text('Show earlier orders'),
              ),
          ],
        );
      },
    ),
  );
}

class Requests extends StatelessWidget {
  const Requests({super.key});
  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: FirebaseFirestore.instance
        .collection('serviceRequests')
        .orderBy('timestamp')
        .snapshots(),
    builder: (c, s) => Column(
      children: [
        for (final d in s.data?.docs ?? <QueryDocumentSnapshot>[])
          ListTile(
            leading: const Icon(Icons.room_service),
            title: Text("Table ${d['tableId']} • ${d['kind']}"),
            trailing: IconButton(
              tooltip: 'Complete request',
              onPressed: () => runAction(c, d.reference.delete),
              icon: const Icon(Icons.done),
            ),
          ),
      ],
    ),
  );
}

class Ticket extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool kitchen;
  const Ticket({super.key, required this.doc, required this.kitchen});
  @override
  State<Ticket> createState() => _Ticket();
}

class _Ticket extends State<Ticket> {
  Razorpay? gateway;
  @override
  void dispose() {
    gateway?.clear();
    super.dispose();
  }

  Future<void> pay() async {
    final fn = FirebaseFunctions.instance.httpsCallable('payment');
    final id = widget.doc.id;
    final r = await fn.call({'id': id});
    if (!mounted) return;
    gateway?.clear();
    gateway = Razorpay()
      ..on(
        Razorpay.EVENT_PAYMENT_SUCCESS,
        (PaymentSuccessResponse p) => runAction(context, () async {
          await fn.call({
            'id': id,
            'paymentId': p.paymentId,
            'signature': p.signature,
          });
        }),
      )
      ..on(Razorpay.EVENT_PAYMENT_ERROR, (PaymentFailureResponse p) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Payment incomplete. Check status before retrying.',
              ),
            ),
          );
        }
      })
      ..open(Map<String, dynamic>.from(r.data));
  }

  Future<void> change(String target, {int? index}) async {
    final doc = widget.doc, old = doc.get('status');
    String reason = widget.kitchen ? '' : 'Cancelled by customer';
    if (index == null) {
      final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text('Set order to $target?'),
          content: target == 'Cancelled' && widget.kitchen
              ? TextField(
                  onChanged: (v) => reason = v.trim(),
                  decoration: const InputDecoration(labelText: 'Reason'),
                )
              : null,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Back'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (yes != true) return;
      if (target == 'Cancelled' && reason.isEmpty) {
        throw Exception('Enter a reason');
      }
    }
    await FirebaseFirestore.instance.runTransaction((t) async {
      final m = (await t.get(doc.reference)).data()!;
      if (m['status'] != old) {
        throw Exception('Status changed. Refresh and retry.');
      }
      final flags = List<bool>.from(
        m['preparedItems'] ??
            [for (final i in m['items']) i['prepared'] == true],
      );
      if (index != null) flags[index] = true;
      final next = index == null
          ? target
          : flags.every((x) => x)
          ? 'Ready'
          : old;
      if (next == 'Cancelled' && m['gatewayId'] != null) {
        throw Exception('Payment started. Contact the counter.');
      }
      final field = const {
        'Preparing': 'acceptedAt',
        'Ready': 'readyAt',
        'Served': 'servedAt',
      }[next];
      t.update(doc.reference, {
        'status': next,
        if (next == 'Cancelled') 'cancelReason': reason,
        if (field != null && old != next) field: FieldValue.serverTimestamp(),
        if (index != null || next == 'Ready')
          'preparedItems': next == 'Ready'
              ? List.filled(flags.length, true)
              : flags,
      });
    });
    if (target == 'Cancelled') {
      unawaited(FirebaseAnalytics.instance.logEvent(name: 'order_cancelled'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.doc.data(),
        theme = Theme.of(context),
        colors = theme.colorScheme;
    final status = m['status'],
        items = m['items'] as List,
        flags = m['preparedItems'] as List?;
    const stages = ['Pending', 'Preparing', 'Ready', 'Served'];
    final step = stages.indexOf(status);
    final minutes = DateTime.now()
        .difference((m['timestamp'] as Timestamp).toDate())
        .inMinutes;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "#${m['tokenNumber'] ?? widget.doc.id}   ·   Table ${m['tableId'] ?? m['table']}",
              style: theme.textTheme.titleLarge,
            ),
            if (widget.kitchen)
              Chip(
                avatar: Icon(
                  Icons.timer_outlined,
                  color: minutes > 10
                      ? colors.error
                      : minutes >= 5
                      ? Colors.amber.shade800
                      : colors.primary,
                ),
                label: Text('$status   ·   $minutes min'),
              ),
            if (!widget.kitchen && step >= 0 && step < 2)
              Text(
                'Estimated wait  ${(15 - minutes).clamp(1, 15)} min  ·  approximate',
              ),
            if (!widget.kitchen &&
                step == 3 &&
                items.every((i) => i['productId'] != null))
              OutlinedButton.icon(
                icon: const Icon(Icons.replay),
                label: const Text('Add again at current prices'),
                onPressed: () => runAction(context, () async {
                  final container = ProviderScope.containerOf(
                    context,
                    listen: false,
                  );
                  final products = await container.read(
                    productsStreamProvider.future,
                  );
                  if (!context.mounted) return;
                  final cart = container.read(cartProvider.notifier);
                  int count = 0;
                  for (final i in items) {
                    final p = products
                        .where((p) => p.id == i['productId'] && p.inStock)
                        .firstOrNull;
                    if (p == null) continue;
                    final extras = List<String>.from(i['addOns'] ?? []);
                    final selected = p.addOns
                        .where((a) => extras.contains(a['name']))
                        .toList();
                    if (selected.length != extras.length) continue;
                    cart.addItem(
                      p.name,
                      selected.fold<int>(
                        p.price,
                        (v, a) => v + (a['price'] as int),
                      ),
                      p.assetPath ?? p.imageUrl ?? '',
                      i['qty'],
                      productId: p.id,
                      note: i['note'] ?? '',
                      addOns: extras,
                    );
                    count++;
                  }
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '$count of ${items.length} dishes added. Review your cart.',
                      ),
                    ),
                  );
                }),
              ),
            if (!widget.kitchen && step >= 0)
              for (final (i, label) in stages.indexed)
                Row(
                  children: [
                    Icon(
                      i <= step
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: i <= step ? colors.primary : colors.outline,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: i == step ? theme.textTheme.titleMedium : null,
                    ),
                  ],
                ),
            if (status == 'Cancelled')
              Text("Cancelled • ${m['cancelReason'] ?? ''}"),
            const Divider(),
            for (final (i, item) in items.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text("${item['qty']} × ${item['name']}"),
                subtitle: Text(
                  [...?item['addOns'], item['note'] ?? ''].join('  '),
                ),
                leading: Checkbox(
                  value: flags?[i] ?? item['prepared'] == true,
                  onChanged: widget.kitchen && step == 1 && flags?[i] != true
                      ? (_) =>
                            runAction(context, () => change(status, index: i))
                      : null,
                ),
              ),
            Text(
              "₹${m['total']}   ·   ${m['paymentStatus'] ?? 'Unpaid'}",
              style: theme.textTheme.titleMedium,
            ),
            if (widget.kitchen &&
                step >= 0 &&
                m['paymentStatus'] == 'Unpaid' &&
                m['gatewayId'] == null)
              OutlinedButton.icon(
                icon: const Icon(Icons.payments_outlined),
                label: Text('Collect INR ${m['total']}'),
                onPressed: () => runAction(context, () async {
                  final ref = widget.doc.reference;
                  final paid = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: Text('Received INR ${m['total']} at the counter?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Back'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Confirm receipt'),
                        ),
                      ],
                    ),
                  );
                  if (paid == true) {
                    await FirebaseFirestore.instance.runTransaction((t) async {
                      final current = (await t.get(ref)).data()!;
                      if (current['status'] == 'Cancelled' ||
                          current['paymentStatus'] != 'Unpaid' ||
                          current['gatewayId'] != null) {
                        throw Exception('Refresh payment status');
                      }
                      t.update(ref, {
                        'paymentStatus': 'Paid',
                        'paidAt': FieldValue.serverTimestamp(),
                      });
                    });
                  }
                }),
              ),
            Wrap(
              spacing: 8,
              children: [
                if (widget.kitchen && step >= 0 && step < 3)
                  FilledButton(
                    onPressed: () =>
                        runAction(context, () => change(stages[step + 1])),
                    child: Text(
                      ['Accept & prepare', 'Mark ready', 'Mark served'][step],
                    ),
                  ),
                if ((step == 0 || widget.kitchen && step == 1) &&
                    m['gatewayId'] == null &&
                    m['paymentStatus'] != 'Paid')
                  TextButton(
                    onPressed: () =>
                        runAction(context, () => change('Cancelled')),
                    child: Text(widget.kitchen ? 'Reject' : 'Cancel order'),
                  ),
                if (!widget.kitchen &&
                    step >= 0 &&
                    m['paymentStatus'] == 'Unpaid' &&
                    const bool.fromEnvironment('RAZORPAY_TEST'))
                  FilledButton(
                    onPressed: () => runAction(context, pay),
                    child: const Text('Pay online • Test'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
