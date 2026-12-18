import 'package:material_ui/material_ui.dart';

enum OrderStatus {
  pending,
  preparing,
  ready,
  served,
  cancelled;

  ({String label, Color color}) presentation(ColorScheme colors) {
    return switch (this) {
      OrderStatus.pending => (label: 'Pending', color: colors.tertiary),
      OrderStatus.preparing => (label: 'Preparing', color: colors.secondary),
      OrderStatus.ready => (label: 'Ready', color: colors.primary),
      OrderStatus.served => (label: 'Served', color: colors.onSurfaceVariant),
      OrderStatus.cancelled => (label: 'Cancelled', color: colors.error),
    };
  }
}
