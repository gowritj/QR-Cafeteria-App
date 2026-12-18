import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scandine/core/theme/app_spacing.dart';
import 'package:scandine/core/widgets/app_button.dart';
import 'package:scandine/data/repositories/auth_repository.dart';
import 'package:scandine/features/admin/admin_dashboard_page.dart';
import 'package:scandine/features/auth/staff_login_page.dart';
import 'package:scandine/features/menu/table_scan_page.dart';
import 'package:scandine/features/staff/staff_dashboard_page.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage> {
  bool _logoVisible = false;
  bool _isRouting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _logoVisible = true);
    });
  }

  void _routeToDashboard(String role) {
    if (_isRouting) return;
    _isRouting = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) {
        _isRouting = false;
        return;
      }

      final dashboard = role == 'admin'
          ? const AdminDashboardPage()
          : const StaffDashboardPage();
      Navigator.of(
        context,
      ).pushReplacement(MaterialPageRoute<void>(builder: (_) => dashboard));
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentStaffOrAdminRoleProvider, (previous, next) {
      next.whenData((role) {
        if (role != null) _routeToDashboard(role);
      });
    });
    final session = ref.watch(currentStaffOrAdminRoleProvider);
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: AnimatedScale(
                    scale: _logoVisible ? 1 : 0.88,
                    duration: const Duration(milliseconds: 650),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: _logoVisible ? 1 : 0,
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOut,
                      child: Semantics(
                        image: true,
                        label: 'ScanDine',
                        child: Image.asset(
                          'assets/images/scandine.png',
                          width: 280,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              AppButton(
                label: 'Scan table QR',
                icon: Icons.qr_code_scanner,
                onPressed: () {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const TableScanPage(),
                    ),
                  );
                },
              ),
              if (session.isLoading) ...[
                const SizedBox(height: AppSpacing.md),
                const SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ],
              if (session.hasError) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Could not verify saved sign-in: ${session.error}',
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: colors.error),
                  textAlign: TextAlign.center,
                ),
                TextButton(
                  onPressed: () =>
                      ref.invalidate(currentStaffOrAdminRoleProvider),
                  child: const Text('Retry sign-in check'),
                ),
              ],
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const StaffLoginPage(),
                    ),
                  );
                },
                child: const Text('Staff / Admin sign in'),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
  }
}
