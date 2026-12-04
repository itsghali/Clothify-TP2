import 'dart:async';

import 'package:clothify/cart/cart_entry.dart';
import 'package:clothify/catalogue/catalogue_home.dart';
import 'package:clothify/catalogue/clothing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const first = CartEntry(id: 'first-jacket', clothingId: 'jacket');
  const second = CartEntry(id: 'second-jacket', clothingId: 'jacket');
  const shirt = CartEntry(id: 'one-shirt', clothingId: 'shirt');

  testWidgets('empty cart keeps navigation and shows 0 DH without actions', (
    tester,
  ) async {
    await tester.pumpWidget(cartApp(() => Stream.value(const [])));
    await openCart(tester);

    expect(find.text('Votre panier est vide.'), findsOneWidget);
    expect(find.text('Total : 0 DH'), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(
      tester
          .widget<BottomNavigationBar>(find.byType(BottomNavigationBar))
          .currentIndex,
      1,
    );
  });

  testWidgets('duplicates count toward the total and removal targets one ID', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(400, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final entries = StreamController<List<CartEntry>>();
    final catalogue = StreamController<List<Clothing>>();
    addTearDown(entries.close);
    addTearDown(catalogue.close);
    final remove = Completer<void>();
    final removed = <String>[];
    await tester.pumpWidget(
      cartApp(
        () => entries.stream,
        watchClothes: () => catalogue.stream,
        remove: (id) {
          removed.add(id);
          return remove.future;
        },
      ),
    );
    catalogue.add(clothes());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Panier'));
    await tester.pump();
    entries.add(const [first, second, shirt]);
    await tester.pumpAndSettle();

    expect(find.text('Veste Denim'), findsNWidgets(2));
    expect(find.text('Taille M'), findsNWidgets(2));
    expect(find.text('Taille S'), findsOneWidget);
    expect(find.text('349 DH'), findsNWidgets(2));
    expect(find.byType(Image), findsNWidgets(3));
    expect(find.byType(IconButton), findsNWidgets(3));
    expect(find.byType(FilledButton), findsNothing);
    expect(find.text('Total : 797 DH'), findsOneWidget);

    final target = find.descendant(
      of: find.byKey(const ValueKey('second-jacket')),
      matching: find.byWidgetPredicate(
        (widget) =>
            widget is IconButton && widget.tooltip == 'Retirer Veste Denim',
      ),
    );
    await tester.tap(target);
    await tester.pump();
    expect(tester.widget<IconButton>(target).onPressed, isNull);
    expect(removed, ['second-jacket']);
    remove.complete();
    entries.add(const [first, shirt]);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('first-jacket')), findsOneWidget);
    expect(find.byKey(const ValueKey('second-jacket')), findsNothing);
    expect(find.text('Total : 448 DH'), findsOneWidget);

    catalogue.add(clothes(shirtPrice: 109));
    await tester.pumpAndSettle();
    expect(find.text('109 DH'), findsOneWidget);
    expect(find.text('Total : 458 DH'), findsOneWidget);
  });

  testWidgets('failed removal keeps the row and shows feedback', (
    tester,
  ) async {
    await tester.pumpWidget(
      cartApp(
        () => Stream.value(const [first]),
        remove: (_) async => throw StateError('Write failed'),
      ),
    );
    await openCart(tester);
    await tester.tap(find.byTooltip('Retirer Veste Denim'));
    await tester.pumpAndSettle();

    expect(find.text('Impossible de retirer cet article.'), findsOneWidget);
    expect(find.text('Veste Denim'), findsOneWidget);
    expect(find.text('Total : 349 DH'), findsOneWidget);
  });
}

Widget cartApp(
  Stream<List<CartEntry>> Function() watchCart, {
  Stream<List<Clothing>> Function()? watchClothes,
  Future<void> Function(String)? remove,
}) => MaterialApp(
  home: CatalogueHome(
    watchClothes: watchClothes ?? () => Stream.value(clothes()),
    addToCart: (_) async {},
    watchCart: watchCart,
    removeFromCart: remove ?? (_) async {},
    profilePage: const SizedBox.shrink(),
  ),
);

Future<void> openCart(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text('Panier'));
  await tester.pumpAndSettle();
}

List<Clothing> clothes({int shirtPrice = 99}) => [
  const Clothing(
    id: 'jacket',
    imageUrl: 'https://example.test/jacket.jpg',
    title: 'Veste Denim',
    category: 'Veste',
    size: 'M',
    brand: 'Clothify',
    price: 349,
  ),
  Clothing(
    id: 'shirt',
    imageUrl: 'https://example.test/shirt.jpg',
    title: 'T-shirt Basic',
    category: 'Haut',
    size: 'S',
    brand: 'Clothify',
    price: shirtPrice,
  ),
];
