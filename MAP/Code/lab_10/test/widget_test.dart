import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shoe_shop/models/product.dart';
import 'package:shoe_shop/models/shop_user.dart';

import 'test_app.dart';

void main() {
  testWidgets('sign in shows both validation errors for invalid input', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(account: null));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('auth-email')), 'invalid');
    await tester.enterText(find.byKey(const ValueKey('auth-password')), '123');
    final submit = find.byKey(const ValueKey('auth-submit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(find.text('Invalid email'), findsOneWidget);
    expect(find.text('At least 6 characters'), findsOneWidget);
    expect(find.text('Explore'), findsNothing);
  });

  testWidgets('registration toggles the name field and password reset', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(account: null));
    await tester.pumpAndSettle();
    await tester.tap(find.text('No account yet? Register'));
    await tester.pumpAndSettle();
    expect(find.text('Display name'), findsOneWidget);
    expect(find.text('Forgot password?'), findsNothing);
    expect(find.text('Register'), findsOneWidget);

    await tester.tap(find.text('Already have an account? Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('Display name'), findsNothing);
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  testWidgets('revealing and hiding the password preserves the input', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(account: null));
    await tester.pumpAndSettle();
    final password = find.byKey(const ValueKey('auth-password'));
    final input = find.descendant(
      of: password,
      matching: find.byType(EditableText),
    );
    await tester.enterText(password, 'secret123');
    expect(tester.widget<EditableText>(input).obscureText, isTrue);

    final toggle = find.descendant(
      of: password,
      matching: find.byType(IconButton),
    );
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(input).obscureText, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    final field = tester.widget<EditableText>(input);
    expect(field.obscureText, isTrue);
    expect(field.controller.text, 'secret123');
  });

  testWidgets('password reset confirms the request for the entered email', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(account: null));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('auth-email')),
      'user@example.com',
    );
    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Password reset link has been sent.'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
  });

  testWidgets('customer cannot open product management from the catalog', (
    tester,
  ) async {
    await tester.pumpWidget(testApp(role: UserRole.customer));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.lock), findsOneWidget);
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Manage products'), findsNothing);
    expect(find.byKey(const ValueKey('add-product')), findsNothing);
  });

  testWidgets('authenticated manager can open product management', (
    tester,
  ) async {
    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.lock), findsNothing);
    expect(find.byKey(const ValueKey('profile-button')), findsOneWidget);
    expect(find.text('Explore'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Manage products'), findsOneWidget);
    expect(find.byKey(const ValueKey('add-product')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Selected product is passed to details', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    for (final product in catalogProducts) {
      final card = find.byKey(ValueKey('product-${product.id}'));
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();

      final name = tester.widget<Text>(
        find.byKey(const ValueKey('detail-product-name')),
      );
      final price = tester.widget<Text>(
        find.byKey(const ValueKey('detail-product-price')),
      );
      expect(name.data, product.name);
      expect(price.data, product.formattedPrice);

      await tester.tap(find.byKey(const ValueKey('detail-back')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('Gallery and navigation results work', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(testApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('promo-details')));
    await tester.pumpAndSettle();

    final galleryFinder = find.byKey(const ValueKey('product-pages'));
    await tester.drag(galleryFinder, const Offset(-300, 0));
    await tester.pumpAndSettle();
    var gallery = tester.widget<PageView>(galleryFinder);
    expect(gallery.controller!.page, closeTo(1, .01));

    await tester.tap(find.byKey(const ValueKey('photo-thumbnail-2')));
    await tester.pumpAndSettle();
    gallery = tester.widget<PageView>(galleryFinder);
    expect(gallery.controller!.page, closeTo(2, .01));

    final sizeButton = find.byKey(const ValueKey('detail-size-40'));
    await tester.ensureVisible(sizeButton);
    await tester.tap(sizeButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('confirm-size')));
    await tester.pumpAndSettle();

    await tester.pump(const Duration(seconds: 5));
    final buyButton = find.byKey(const ValueKey('buy-now'));
    await tester.ensureVisible(buyButton);
    await tester.pumpAndSettle();
    await tester.tap(buyButton);
    await tester.pumpAndSettle();
    expect(find.text('Checkout'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('confirm-purchase')));
    await tester.pumpAndSettle();
    expect(
      find.text('Purchase confirmed: Nike Lebron, size 40.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
