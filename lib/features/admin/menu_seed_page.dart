import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/data/repositories/menu_seed_repository.dart';

class MenuSeedPage extends ConsumerStatefulWidget {
  const MenuSeedPage({super.key});

  @override
  ConsumerState<MenuSeedPage> createState() => _MenuSeedPageState();
}

class _MenuSeedPageState extends ConsumerState<MenuSeedPage> {
  late Future<bool> _seedStatus;
  bool _isSeeding = false;

  @override
  void initState() {
    super.initState();
    _seedStatus = kDebugMode
        ? ref.read(menuSeedRepositoryProvider).hasSeededMenu()
        : Future.value(false);
  }

  void _refreshStatus() {
    setState(() {
      _seedStatus = ref.read(menuSeedRepositoryProvider).hasSeededMenu();
    });
  }

  Future<void> _confirmAndSeed() async {
    final shouldSeed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seed the default menu?'),
        content: Text(
          'This writes ${MenuSeedRepository.categories.length} categories '
          'and ${MenuSeedRepository.products.length} products. '
          'The operation can only be run once.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Seed menu'),
          ),
        ],
      ),
    );
    if (!mounted || shouldSeed != true) return;

    setState(() => _isSeeding = true);
    try {
      await ref.read(menuSeedRepositoryProvider).seedMenu();
      if (!mounted) return;
      setState(() {
        _seedStatus = Future.value(true);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Menu seeded successfully.')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Menu seed failed: $error')));
    } finally {
      if (mounted) setState(() => _isSeeding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) {
      return Scaffold(
        appBar: AppBar(title: const Text('Seed default menu')),
        body: const Center(
          child: Text('This tool is only available in debug builds.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Seed default menu')),
      body: FutureBuilder<bool>(
        future: _seedStatus,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return _StatusMessage(
              message: 'Could not verify seed status: ${snapshot.error}',
              actionLabel: 'Retry',
              onAction: _refreshStatus,
            );
          }
          if (snapshot.data == true) {
            return _StatusMessage(
              message: 'The default menu has already been seeded.',
            );
          }

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.restaurant_menu_outlined, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'Seed ${MenuSeedRepository.categories.length} categories '
                    'and ${MenuSeedRepository.products.length} products '
                    'from the original hardcoded menu.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _isSeeding ? null : _confirmAndSeed,
                    child: _isSeeding
                        ? const CircularProgressIndicator()
                        : const Text('Seed menu once'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
