import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shoe_shop/data/auth_repository.dart';
import 'package:shoe_shop/models/shop_user.dart';

import '../test/test_app.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> fill(WidgetTester tester, Finder field, String value) async {
    await tester.ensureVisible(field);
    await tester.enterText(field, value);
    await tester.pumpAndSettle();
  }

  testWidgets('administrator creates a product and opens it in the catalog', (
    tester,
  ) async {
    const admin = AuthAccount(
      id: 'admin-test-user',
      displayName: 'Admin',
      email: 'admin@example.com',
      emailVerified: true,
      providers: ['password'],
    );
    await tester.pumpWidget(testApp(account: admin, role: UserRole.admin));
    await tester.pumpAndSettle();
    await tap(tester, find.byIcon(Icons.inventory_2_outlined));
    expect(find.text('Administrator'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('add-product')));

    const name = 'Aero Runner';
    await fill(tester, find.byKey(const ValueKey('product-name-field')), name);
    await fill(tester, find.widgetWithText(TextFormField, 'Price, USD'), '149');
    await fill(tester, find.widgetWithText(TextFormField, 'Location'), 'Minsk');
    await fill(
      tester,
      find.widgetWithText(TextFormField, 'Description'),
      'Light running shoes',
    );
    await tap(tester, find.byKey(const ValueKey('save-product')));
    expect(find.text('Manage products'), findsOneWidget);
    expect(find.text(name), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tap(tester, find.text(name));
    expect(find.text(name), findsOneWidget);
    expect(find.text('149\$'), findsOneWidget);
  });

  testWidgets('customer adds a favorite, removes it and checks the catalog', (
    tester,
  ) async {
    const customer = AuthAccount(
      id: 'customer-test-user',
      displayName: 'Anna',
      email: 'anna@example.com',
      emailVerified: true,
      providers: ['password'],
    );
    await tester.pumpWidget(
      testApp(account: customer, role: UserRole.customer),
    );
    await tester.pumpAndSettle();
    final heart = find.byKey(const ValueKey('favorite-nike-shoe'));
    expect(find.byIcon(Icons.lock), findsOneWidget);
    expect(tester.widget<IconButton>(heart).tooltip, 'Add to favorites');
    await tap(tester, heart);
    await tap(tester, find.byIcon(Icons.favorite_outline_rounded));
    expect(find.text('Anna · Favorites'), findsOneWidget);
    expect(find.text('Nike Shoe'), findsOneWidget);
    await tap(tester, find.byKey(const ValueKey('remove-favorite-nike-shoe')));
    expect(find.text('Nike Shoe'), findsNothing);
    expect(find.text('Nike Lebron'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<IconButton>(heart).tooltip, 'Add to favorites');
  });

  testWidgets('sign in, inspect the current account and sign out', (
    tester,
  ) async {
    const account = MemoryAuthRepository.manager;
    await tester.pumpWidget(testApp(account: null));
    await tester.pumpAndSettle();
    await fill(tester, find.byKey(const ValueKey('auth-email')), account.email);
    await fill(
      tester,
      find.byKey(const ValueKey('auth-password')),
      'test-password',
    );
    await tap(tester, find.byKey(const ValueKey('auth-submit')));
    await tap(tester, find.byKey(const ValueKey('profile-button')));

    expect(find.text('Current user'), findsOneWidget);
    expect(find.text(account.displayName), findsWidgets);
    expect(find.text(account.email), findsOneWidget);
    expect(find.text(account.id), findsOneWidget);
    expect(find.text('Online'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sign out'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tap(tester, find.text('Sign out'));
    expect(find.byKey(const ValueKey('auth-submit')), findsOneWidget);
    expect(find.text('Current user'), findsNothing);
  });
}
