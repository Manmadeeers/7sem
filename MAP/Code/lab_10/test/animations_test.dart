import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/models/product.dart';
import 'package:shoe_shop/screens/checkout_screen.dart';
import 'package:shoe_shop/theme.dart';
import 'package:shoe_shop/widgets/shared.dart';
import 'package:shoe_shop/widgets/shop_animations.dart';

import 'test_app.dart';

void main() {
  test('variant 13 uses exponential easing with exact endpoints', () {
    const curve = ExponentialInCurve();
    expect(curve.transform(0), 0);
    expect(curve.transform(.5), 1 / 32);
    expect(curve.transform(.9), closeTo(.5, 1e-10));
    expect(curve.transform(1), 1);
  });

  testWidgets('promo shoes slide into view before the button scales up', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    final button = find.byKey(const ValueKey('promo-details'));
    for (var frame = 0; frame < 20 && button.evaluate().isEmpty; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    final scale = tester
        .widget<ScaleTransition>(
          find
              .ancestor(of: button, matching: find.byType(ScaleTransition))
              .first,
        )
        .scale;
    final position = tester
        .widget<SlideTransition>(
          find
              .ancestor(
                of: find.bySemanticsLabel('Two floating white sneakers'),
                matching: find.byType(SlideTransition),
              )
              .first,
        )
        .position;
    await tester.pump(const Duration(milliseconds: 400));
    expect(position.value.dy, inExclusiveRange(-.32, 0));
    expect(scale.value, 0);
    await tester.pump(const Duration(milliseconds: 400));
    expect(position.value, Offset.zero);
    expect(scale.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(scale.value, 1);
  });

  testWidgets('favorite pulses and changes color on a state change', (
    tester,
  ) async {
    Future<void> render(bool favorite) => tester.pumpWidget(
      MaterialApp(
        home: Center(child: FavoriteIcon(favorite: favorite)),
      ),
    );
    double scale() => tester
        .widget<ScaleTransition>(
          find.descendant(
            of: find.byType(FavoriteIcon),
            matching: find.byType(ScaleTransition),
          ),
        )
        .scale
        .value;

    await render(false);
    expect(scale(), 1);
    await render(true);
    await tester.pump(const Duration(milliseconds: 144));
    expect(scale(), closeTo(1.35, .001));
    final color = tester.widget<Icon>(find.byIcon(Icons.favorite)).color;
    expect(color, isNot(ShopColors.ink));
    expect(color, isNot(ShopColors.orange));
    await tester.pumpAndSettle();
    expect(scale(), 1);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.favorite)).color,
      ShopColors.orange,
    );
  });

  testWidgets(
    'gallery tracks the photo and size feedback waits for the highlight',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(testApp());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('promo-details')));
      await tester.pumpAndSettle();

      final dots = find.byWidgetPredicate(
        (widget) =>
            widget is AnimatedContainer && widget.curve is ExponentialInCurve,
      );
      final thumbnail = find.byKey(const ValueKey('photo-thumbnail-1'));
      // Each indicator includes two 4 px margins.
      expect(tester.getSize(dots.at(1)).width, 14);
      await tester.tap(thumbnail);
      await tester.pumpAndSettle();
      expect(tester.getSize(dots.first).width, 14);
      expect(tester.getSize(dots.at(1)).width, 28);
      expect(
        tester
            .widget<AnimatedOpacity>(
              find.descendant(
                of: thumbnail,
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .opacity,
        1,
      );

      final size = find.byKey(const ValueKey('detail-size-40'));
      await tester.ensureVisible(size);
      await tester.tap(size);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('size-39')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      final tilt = tester.widget<RotationTransition>(
        find.byWidgetPredicate(
          (widget) => widget is RotationTransition && widget.child is ShoeImage,
        ),
      );
      expect(tilt.turns.value, lessThan(0));
      await tester.pumpAndSettle();
      expect(tilt.turns.value, 0);
      await tester.tap(find.byKey(const ValueKey('confirm-size')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.text('Selected size: 39'), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text('Selected size: 39'), findsOneWidget);
    },
  );

  testWidgets('checkout reveals the name before the summary and confirmation', (
    tester,
  ) async {
    final product = catalogProducts.first;
    await tester.pumpWidget(
      MaterialApp(
        home: CheckoutScreen(
          selection: PurchaseSelection(product: product, size: 40),
        ),
      ),
    );
    double opacity(String text) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(text),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;

    await tester.pump(const Duration(milliseconds: 300));
    expect(opacity(product.name), inExclusiveRange(0, 1));
    expect(opacity('Total'), 0);
    expect(opacity('Confirm purchase'), 0);
    await tester.pump(const Duration(milliseconds: 300));
    expect(opacity(product.name), 1);
    expect(opacity('Total'), inExclusiveRange(0, 1));
    expect(opacity('Confirm purchase'), 0);
    await tester.pumpAndSettle();
    expect(opacity('Confirm purchase'), 1);
  });
}
