import 'dart:async';

import 'package:clothify/catalogue/catalogue_home.dart';
import 'package:clothify/catalogue/clothing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('catalogue starts on Acheter and adapts to all approved widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final (width, columns) in [(400.0, 2), (800.0, 3), (1440.0, 4)]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpWidget(app(() => Stream.value([jacket()])));
      await tester.pumpAndSettle();
      final nav = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(nav.currentIndex, 0);
      expect(nav.items.map((item) => item.label), [
        'Acheter',
        'Panier',
        'Profil',
      ]);
      expect(nav.selectedItemColor, isNot(nav.unselectedItemColor));
      final grid = tester.widget<GridView>(find.byType(GridView));
      expect(
        (grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        columns,
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Veste denim'), findsOneWidget);
      expect(find.text('Taille M'), findsOneWidget);
      expect(find.text('249 DH'), findsOneWidget);
    }
  });

  testWidgets(
    'details show the right item and each completed tap adds it once',
    (tester) async {
      final additions = <String>[];
      await tester.pumpWidget(
        app(
          () => Stream.value([jacket()]),
          addToCart: (id) async => additions.add(id),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Veste denim'));
      await tester.pumpAndSettle();

      expect(find.text('Veste denim'), findsOneWidget);
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('Catégorie : Veste'), findsOneWidget);
      expect(find.text('Taille : M'), findsOneWidget);
      expect(find.text('Marque : Clothify'), findsOneWidget);
      expect(find.text('249 DH'), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      await tester.ensureVisible(find.text('Ajouter au panier'));
      await tester.tap(find.text('Ajouter au panier'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ajouter au panier'));
      await tester.pumpAndSettle();
      expect(additions, ['veste-denim', 'veste-denim']);
      await tester.ensureVisible(find.text('Retour'));
      await tester.tap(find.text('Retour'));
      await tester.pumpAndSettle();
      expect(find.byType(GridView), findsOneWidget);
      expect(find.text('Veste denim'), findsOneWidget);
    },
  );

  testWidgets('a changed catalogue value refreshes the visible price', (
    tester,
  ) async {
    final stream = StreamController<List<Clothing>>();
    addTearDown(stream.close);
    await tester.pumpWidget(app(() => stream.stream));
    await tester.pump();
    stream.add([jacket()]);
    await tester.pumpAndSettle();
    expect(find.text('249 DH'), findsOneWidget);
    stream.add([jacket(price: 269)]);
    await tester.pumpAndSettle();
    expect(find.text('249 DH'), findsNothing);
    expect(find.text('269 DH'), findsOneWidget);
  });
}

Widget app(
  Stream<List<Clothing>> Function() watchClothes, {
  Future<void> Function(String)? addToCart,
}) => MaterialApp(
  home: CatalogueHome(
    watchClothes: watchClothes,
    addToCart: addToCart ?? (_) async {},
    watchCart: () => Stream.value(const []),
    removeFromCart: (_) async {},
    profilePage: const SizedBox.shrink(),
  ),
);

Clothing jacket({int price = 249}) => Clothing(
  id: 'veste-denim',
  imageUrl: 'https://example.test/veste.jpg',
  title: 'Veste denim',
  category: 'Veste',
  size: 'M',
  brand: 'Clothify',
  price: price,
);
