import '../menu/personal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/features/cart/cart_notifier.dart';
import 'package:scandine/features/orders/order_history_page.dart';
import 'package:scandine/features/menu/table_scan_page.dart';
import 'package:scandine/data/repositories/auth_repository.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.tableId});

  final String tableId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(title: const Text("Profile"), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            const CircleAvatar(radius: 50, child: Icon(Icons.person, size: 50)),

            const SizedBox(height: 16),

            const Personal(), // TABLE ID
            Text(
              "Table ID: $tableId",
              style: const TextStyle(color: Colors.grey, fontSize: 16),
            ),

            const SizedBox(height: 30),

            // OPTIONS
            ListTile(
              leading: const Icon(Icons.receipt_long),
              title: const Text("Order History"),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OrderHistoryPage(tableId: tableId),
                  ),
                );
              },
            ),

            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text("Help & Support"),
              onTap: () => showDialog(
                context: context,
                builder: (c) => const AlertDialog(
                  title: Text('Help & support'),
                  content: Text(
                    'Open Order History to check your token or cancel a pending order. For changes after acceptance, request a waiter from the menu or speak to the counter. Guest history is tied to this session.',
                  ),
                ),
              ),
            ),

            // LOGOUT BUTTON
            ElevatedButton.icon(
              onPressed: () async {
                ref.read(cartProvider.notifier).clear();
                await ref.read(authRepositoryProvider).signOut();
                if (!context.mounted) return;
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const TableScanPage()),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.logout),
              label: const Text("Logout"),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
