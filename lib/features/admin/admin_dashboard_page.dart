import 'operations.dart';
import '../orders/board.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:scandine/features/auth/staff_login_page.dart';
import 'package:scandine/features/staff/product_management_page.dart';
import 'package:scandine/features/admin/menu_seed_page.dart';

class AdminDashboardPage extends ConsumerStatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  ConsumerState<AdminDashboardPage> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends ConsumerState<AdminDashboardPage>
    with SingleTickerProviderStateMixin {
  late TabController tabController;

  @override
  void dispose() {
    tabController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    tabController = TabController(length: 3, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        actions: [
          if (kDebugMode)
            IconButton(
              tooltip: "Seed default menu",
              icon: const Icon(Icons.playlist_add),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const MenuSeedPage()),
                );
              },
            ),
          IconButton(
            tooltip: "Manage products",
            icon: const Icon(Icons.add_box),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ProductManagementPage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: "Sign out",
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const StaffLoginPage()),
                (route) => false,
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: tabController,
          tabs: const [
            Tab(text: "Manage"),
            Tab(text: "Orders"),
            Tab(text: "Sales"),
          ],
        ),
      ),
      body: TabBarView(
        controller: tabController,
        children: const [Operations(), OrderBoard(kitchen: true), Sales()],
      ),
    );
  }
}
