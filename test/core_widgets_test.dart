import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scandine/core/widgets/product_card.dart';
import 'package:scandine/core/widgets/status_chip.dart';
import 'package:scandine/data/models/order_status.dart';
import 'package:scandine/data/models/product.dart';

void main() {
  testWidgets('product card quick add becomes a quantity stepper', (
    tester,
  ) async {
    final product = Product(
      id: 'tea',
      name: 'Masala Tea',
      description: 'Spiced tea',
      price: 35,
      categoryId: 'beverages',
      isVeg: true,
    );

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: ProductCard(product: product)),
        ),
      ),
    );

    expect(find.text('Add'), findsOneWidget);
    await tester.tap(find.text('Add'));
    await tester.pump();

    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byTooltip('Increase quantity'));
    await tester.pump();
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();
    await tester.tap(find.byTooltip('Decrease quantity'));
    await tester.pump();
    expect(find.text('Add'), findsOneWidget);
  });

  testWidgets('status chip uses the enum presentation label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: StatusChip(status: OrderStatus.cancelled)),
      ),
    );

    expect(find.text('Cancelled'), findsOneWidget);
  });
}
