import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pdf;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../../data/repositories/product_image_repository.dart';
import '../orders/board.dart';
import 'qr_generator_page.dart';

const fields = <String, Map<String, dynamic>>{
  'tables': {'active': true},
  'categories': {'title': '', 'image': '', 'order': 0},
  'coupons': {
    'type': 'percent',
    'value': 10,
    'minCart': 0,
    'expiresAt': '',
    'active': true,
  },
  'banners': {'title': '', 'image': '', 'active': true},
  'users': {'name': '', 'role': 'staff'},
  'config': {
    'gstPercent': 5.0,
    'platformFee': 10,
    'open': true,
    'acceptingOrders': true,
  },
};

class Operations extends StatelessWidget {
  const Operations({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      for (final key in fields.keys)
        Card(
          child: ListTile(
            title: Text(
              const {
                    'users': 'Team access',
                    'config': 'Pricing & order availability',
                  }[key] ??
                  key[0].toUpperCase() + key.substring(1),
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => Manage(key)),
            ),
          ),
        ),
    ],
  );
}

class Manage extends StatelessWidget {
  final String group;
  const Manage(this.group, {super.key});
  CollectionReference<Map<String, dynamic>> get collection =>
      FirebaseFirestore.instance.collection(group);
  Future<void> edit(
    BuildContext context, [
    QueryDocumentSnapshot<Map<String, dynamic>>? doc,
  ]) async {
    final defaults = fields[group]!, values = {...defaults};
    for (final k in defaults.keys) {
      values[k] = doc?.data()[k] ?? defaults[k];
    }
    if (group == 'coupons') {
      values['expiresAt'] =
          ((values['expiresAt'] as dynamic) is Timestamp
                  ? values['expiresAt'].toDate()
                  : DateTime.now().add(const Duration(days: 30)))
              .toString()
              .substring(0, 16);
    }
    String id = doc?.id ?? (group == 'config' ? 'pricing' : '');
    final form = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => AlertDialog(
          title: Text(group),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (group == 'users')
                    const Text(
                      'First create the email account in Firebase Authentication. Paste its UID here. Disabled removes team access.',
                    ),
                  TextFormField(
                    initialValue: id,
                    enabled: doc == null && group != 'config',
                    decoration: InputDecoration(
                      labelText: group == 'users'
                          ? 'Firebase UID'
                          : group == 'coupons'
                          ? 'Coupon code'
                          : 'ID',
                    ),
                    validator: (v) => v!.trim().isEmpty || v.contains('/')
                        ? 'Enter a valid ID'
                        : null,
                    onChanged: (v) => id = v.trim(),
                  ),
                  for (final k in defaults.keys)
                    if (defaults[k] is bool)
                      SwitchListTile(
                        title: Text(k),
                        value: values[k],
                        onChanged: (v) => refresh(() => values[k] = v),
                      )
                    else if (['role', 'type'].contains(k))
                      DropdownButtonFormField<String>(
                        initialValue: values[k],
                        items: [
                          for (final x
                              in k == 'role'
                                  ? ['staff', 'admin', 'disabled']
                                  : ['flat', 'percent'])
                            DropdownMenuItem(value: x, child: Text(x)),
                        ],
                        onChanged: (v) => values[k] = v,
                      )
                    else
                      TextFormField(
                        key: ValueKey(k == 'image' ? values[k] : k),
                        initialValue: values[k].toString(),
                        decoration: InputDecoration(
                          labelText: k == 'expiresAt'
                              ? 'Expiry YYYY-MM-DD HH:mm'
                              : k,
                        ),
                        validator: (v) {
                          if (defaults[k] is num) {
                            final n = defaults[k] is int
                                ? int.tryParse(v!)
                                : double.tryParse(v!);
                            if (n == null ||
                                !n.isFinite ||
                                n < 0 ||
                                k == 'gstPercent' && n > 100) {
                              return 'Invalid amount';
                            }
                          }
                          if (k == 'expiresAt' &&
                              DateTime.tryParse(v!) == null) {
                            return 'Invalid date';
                          }
                          return v!.trim().isEmpty ? 'Required' : null;
                        },
                        onChanged: (v) => values[k] = v.trim(),
                      ),
                  if (values.containsKey('image'))
                    TextButton(
                      onPressed: () => runAction(c, () async {
                        final file = await ImagePicker().pickImage(
                          source: ImageSource.gallery,
                          imageQuality: 85,
                        );
                        if (file == null) return;
                        final url =
                            await ProductImageRepository(
                              FirebaseStorage.instance,
                            ).uploadProductImage(
                              bytes: await file.readAsBytes(),
                              fileName: file.name,
                              contentType: file.mimeType ?? 'image/jpeg',
                            );
                        if (c.mounted) refresh(() => values['image'] = url);
                      }),
                      child: const Text('Upload photo'),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) Navigator.pop(c, true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    if (group == 'users' && id == FirebaseAuth.instance.currentUser!.uid) {
      throw Exception('Use another administrator to change your access');
    }
    for (final k in defaults.keys) {
      if (defaults[k] is num) values[k] = num.parse(values[k].toString());
    }
    if (group == 'coupons') {
      id = id.toUpperCase();
      values['code'] = id;
      values['expiresAt'] = Timestamp.fromDate(
        DateTime.parse(values['expiresAt']),
      );
    }
    await collection.doc(id).set(values, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(group),
      actions: [
        IconButton(
          tooltip: 'Add or edit',
          icon: const Icon(Icons.add),
          onPressed: () => runAction(context, () => edit(context)),
        ),
      ],
    ),
    body: StreamBuilder(
      stream: collection.snapshots(),
      builder: (c, s) {
        if (s.hasError) {
          return const Center(child: Text('Unable to load records'));
        }
        if (!s.hasData) return const Center(child: CircularProgressIndicator());
        final docs = s.data!.docs
            .where(
              (d) => group == 'users'
                  ? ['staff', 'admin', 'disabled'].contains(d.data()['role'])
                  : group != 'config' || d.id == 'pricing',
            )
            .toList();
        return ListView(
          children: [
            if (group == 'tables' && docs.isNotEmpty)
              TextButton.icon(
                icon: const Icon(Icons.print),
                label: const Text('Print active table codes'),
                onPressed: () => runAction(c, () async {
                  final file = pdf.Document();
                  for (final d in docs.where(
                    (d) => d.data()['active'] == true,
                  )) {
                    file.addPage(
                      pdf.Page(
                        build: (_) => pdf.Center(
                          child: pdf.Column(
                            mainAxisSize: pdf.MainAxisSize.min,
                            children: [
                              pdf.Text(
                                'ScanDine   /   Table ${d.id}',
                                style: pdf.TextStyle(fontSize: 32),
                              ),
                              pdf.SizedBox(height: 40),
                              pdf.BarcodeWidget(
                                barcode: pdf.Barcode.qrCode(),
                                data: d.id,
                                width: 240,
                                height: 240,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }
                  await Printing.layoutPdf(onLayout: (_) => file.save());
                }),
              ),
            if (docs.isEmpty)
              const Center(child: Text('Tap + to set up your first record')),
            for (final d in docs)
              ListTile(
                title: Text(d.id),
                subtitle: Text(
                  [
                    for (final k in fields[group]!.keys)
                      if (k != 'image') '$k  ${d.data()[k] ?? ""}',
                  ].join('  ·  '),
                ),
                onTap: () => runAction(c, () => edit(c, d)),
                leading: group == 'tables'
                    ? IconButton(
                        tooltip: 'View QR',
                        onPressed: () => Navigator.push(
                          c,
                          MaterialPageRoute(
                            builder: (_) => QRGeneratorPage(tableId: d.id),
                          ),
                        ),
                        icon: const Icon(Icons.qr_code),
                      )
                    : null,
                trailing: ['users', 'config'].contains(group)
                    ? null
                    : IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => runAction(c, () async {
                          if (await showDialog<bool>(
                                context: c,
                                builder: (ctx) => AlertDialog(
                                  title: Text('Delete ${d.id}?'),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: const Text('Keep'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx, true),
                                      child: const Text('Delete'),
                                    ),
                                  ],
                                ),
                              ) ==
                              true) {
                            await d.reference.delete();
                          }
                        }),
                      ),
              ),
          ],
        );
      },
    ),
  );
}

class Sales extends StatefulWidget {
  const Sales({super.key});
  @override
  State<Sales> createState() => _Sales();
}

class _Sales extends State<Sales> {
  DateTime start = DateUtils.dateOnly(DateTime.now()),
      end = DateUtils.dateOnly(DateTime.now());
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      OutlinedButton.icon(
        icon: const Icon(Icons.date_range),
        label: Text(
          '${start.toString().split(" ").first} – ${end.toString().split(" ").first}',
        ),
        onPressed: () async {
          final range = await showDateRangePicker(
            context: context,
            firstDate: DateTime(2020),
            lastDate: DateTime.now(),
          );
          if (range != null && mounted) {
            setState(() {
              start = range.start;
              end = range.end;
            });
          }
        },
      ),
      StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('orders')
            .where(
              'timestamp',
              isGreaterThanOrEqualTo: start,
              isLessThan: DateTime(end.year, end.month, end.day + 1),
            )
            .snapshots(),
        builder: (c, s) {
          if (s.hasError) return const Text('Unable to load sales');
          if (!s.hasData) return const LinearProgressIndicator();
          final orders = s.data!.docs
              .where((d) => d['status'] != 'Cancelled')
              .toList();
          final hours = List.filled(24, 0.0),
              top = <String, int>{},
              split = <String, int>{};
          int total = 0, collected = 0;
          final csv = StringBuffer('Order,Hour,Amount,Status\n');
          for (final d in orders) {
            final hour = (d['timestamp'] as Timestamp).toDate().hour;
            final amount = (d['total'] as num).round();
            total += amount;
            if (d.data()['paymentStatus'] == 'Paid') {
              collected += amount;
            }
            hours[hour] += amount;
            csv.writeln('${d.id},$hour,$amount,${d["status"]}');
            for (final i in d['items']) {
              final qty = (i['qty'] as num).toInt();
              top.update(i['name'], (v) => v + qty, ifAbsent: () => qty);
              split.update(
                i['categoryId'] ?? 'Other',
                (v) => v + qty,
                ifAbsent: () => qty,
              );
            }
          }
          final rank = top.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('₹$total', style: Theme.of(c).textTheme.displaySmall),
              Text(
                'Collected INR $collected · Order value including unpaid orders • ${orders.length} orders • ₹${orders.isEmpty ? 0 : (total / orders.length).round()} average',
              ),
              const SizedBox(height: 24),
              const Text('Order value by hour'),
              SizedBox(
                height: 190,
                child: BarChart(
                  BarChartData(
                    maxY: total == 0 ? 1 : null,
                    titlesData: const FlTitlesData(
                      topTitles: AxisTitles(),
                      rightTitles: AxisTitles(),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: true, interval: 4),
                      ),
                    ),
                    barGroups: [
                      for (int i = 0; i < 24; i++)
                        BarChartGroupData(
                          x: i,
                          barRods: [
                            BarChartRodData(
                              toY: hours[i],
                              width: 6,
                              color: Theme.of(c).colorScheme.primary,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              for (final section in {
                'Top dishes': rank.take(5),
                'By category': split.entries,
              }.entries) ...[
                Text(section.key, style: Theme.of(c).textTheme.titleLarge),
                for (final e in section.value)
                  ListTile(
                    title: Text(e.key),
                    trailing: Text('${e.value} sold'),
                  ),
              ],
              FilledButton.icon(
                icon: const Icon(Icons.share),
                onPressed: () => SharePlus.instance.share(
                  ShareParams(
                    files: [
                      XFile.fromData(
                        Uint8List.fromList(utf8.encode(csv.toString())),
                        mimeType: 'text/csv',
                      ),
                    ],
                    fileNameOverrides: ['orders.csv'],
                  ),
                ),
                label: const Text('Share CSV'),
              ),
            ],
          );
        },
      ),
    ],
  );
}
