import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../orders/board.dart';
import '../../data/repositories/product_repository.dart';
import 'product_detail_page.dart';

Doc? get customer {
  if (Firebase.apps.isEmpty) return null;
  final u = FirebaseAuth.instance.currentUser;
  return u == null
      ? null
      : FirebaseFirestore.instance.collection('users').doc(u.uid);
}

class Heart extends StatelessWidget {
  final String id;
  const Heart(this.id, {super.key});
  @override
  Widget build(BuildContext context) {
    final f = customer?.collection('favourites').doc(id);
    if (f == null) return const SizedBox.shrink();
    return StreamBuilder(
      stream: f.snapshots(),
      builder: (c, s) {
        final liked = s.data?.exists == true;
        return IconButton(
          tooltip: liked ? 'Remove favourite' : 'Save favourite',
          onPressed: () => runAction(
            c,
            () => liked
                ? f.delete()
                : f.set({'savedAt': FieldValue.serverTimestamp()}),
          ),
          icon: Icon(liked ? Icons.favorite : Icons.favorite_border),
        );
      },
    );
  }
}

class Personal extends ConsumerWidget {
  const Personal({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = customer;
    if (user == null) return const SizedBox.shrink();
    final products = ref.watch(productsStreamProvider).asData?.value ?? [];
    return Column(
      children: [
        StreamBuilder(
          stream: user.snapshots(),
          builder: (c, s) {
            final m = s.data?.data();
            return ListTile(
              title: Text(m?['name'] ?? 'Guest'),
              subtitle: Text(m?['phone'] ?? 'Add contact details'),
              trailing: const Icon(Icons.edit),
              onTap: () {
                String name = m?['name'] ?? '', phone = m?['phone'] ?? '';
                showDialog(
                  context: c,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Profile'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextFormField(
                          initialValue: name,
                          decoration: const InputDecoration(labelText: 'Name'),
                          onChanged: (v) => name = v,
                        ),
                        TextFormField(
                          initialValue: phone,
                          decoration: const InputDecoration(labelText: 'Phone'),
                          keyboardType: TextInputType.phone,
                          onChanged: (v) => phone = v,
                        ),
                      ],
                    ),
                    actions: [
                      FilledButton(
                        onPressed: () => runAction(ctx, () async {
                          await user.set({
                            'name': name.trim(),
                            'phone': phone.trim(),
                          }, SetOptions(merge: true));
                          if (ctx.mounted) Navigator.pop(ctx);
                        }),
                        child: const Text('Save'),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
        StreamBuilder(
          stream: user.collection('favourites').snapshots(),
          builder: (c, s) {
            final ids = s.data?.docs.map((d) => d.id).toSet() ?? {};
            return ExpansionTile(
              title: Text('Favourites (${ids.length})'),
              children: [
                for (final p in products)
                  if (ids.contains(p.id))
                    ListTile(
                      title: Text(p.name),
                      trailing: Heart(p.id),
                      onTap: () => Navigator.push(
                        c,
                        MaterialPageRoute(
                          builder: (_) => ProductDetailPage(product: p),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class Specials extends StatefulWidget {
  final Widget fallback;
  const Specials(this.fallback, {super.key});
  @override
  State<Specials> createState() => _Specials();
}

class _Specials extends State<Specials> {
  int page = 0;
  @override
  Widget build(BuildContext context) {
    if (customer == null) return widget.fallback;
    final db = FirebaseFirestore.instance;
    return Column(
      children: [
        StreamBuilder(
          stream: db.doc('config/pricing').snapshots(),
          builder: (c, s) {
            final m = s.data?.data();
            return m?['open'] == false || m?['acceptingOrders'] == false
                ? const Card(
                    child: ListTile(
                      leading: Icon(Icons.schedule),
                      title: Text('Ordering is closed'),
                      subtitle: Text('You can still browse the menu.'),
                    ),
                  )
                : const SizedBox.shrink();
          },
        ),
        StreamBuilder(
          stream: db
              .collection('banners')
              .where('active', isEqualTo: true)
              .snapshots(),
          builder: (c, s) {
            final ads = s.data?.docs;
            if (ads == null || ads.isEmpty) return widget.fallback;
            return Column(
              children: [
                SizedBox(
                  height: 170,
                  child: PageView(
                    onPageChanged: (i) => setState(() => page = i),
                    children: [
                      for (final a in ads)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                a['image'],
                                fit: BoxFit.cover,
                                errorBuilder: (_, e, st) => widget.fallback,
                              ),
                              Align(
                                alignment: Alignment.bottomLeft,
                                child: Card(
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Text(a['title']),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (int i = 0; i < ads.length; i++)
                      Icon(
                        i == page ? Icons.circle : Icons.circle_outlined,
                        size: 12,
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
