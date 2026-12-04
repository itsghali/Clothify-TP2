import 'dart:async';
import 'dart:convert';

import 'package:clothify/clothing_creation/add_clothing_page.dart';
import 'package:clothify/clothing_creation/image_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  void configureViewport(WidgetTester tester) {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(1440, 1600);

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
  }

  final bytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jqRwAAAAASUVORK5CYII=',
  );
  final imageA = SelectedImage(bytes, 'image/png');
  final imageB = SelectedImage(bytes, 'image/png');
  final uploadedA = UploadedImage(
    Uri.parse('https://res.cloudinary.com/demo/image/upload/a.png'),
    null,
  );
  final uploadedB = UploadedImage(
    Uri.parse('https://res.cloudinary.com/demo/image/upload/b.png'),
    null,
  );

  testWidgets('replacing an image ignores its pending classification', (
    tester,
  ) async {
    configureViewport(tester);
    var pickCount = 0;
    final firstPrediction = Completer<String>();
    final nextPrediction = Completer<String>();
    final discarded = <UploadedImage>[];

    await tester.pumpWidget(
      MaterialApp(
        home: AddClothingPage(
          pickImage: () async => pickCount++ == 0 ? imageA : imageB,
          uploadImage: (image) async =>
              identical(image, imageA) ? uploadedA : uploadedB,
          classifyImage: (image) => identical(image, imageA)
              ? firstPrediction.future
              : nextPrediction.future,
          discardImage: (image) async => discarded.add(image),
          createClothing: (_) async {},
          draftId: 'draft',
        ),
      ),
    );
    await tester.tap(find.text('Choisir une image'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remplacer l’image'));
    await tester.pumpAndSettle();

    firstPrediction.complete('Veste');
    await tester.pumpAndSettle();
    expect(find.text('Veste'), findsNothing);
    expect(discarded, [uploadedA]);

    nextPrediction.complete('Short');
    await tester.pumpAndSettle();
    expect(find.text('Short'), findsOneWidget);

    //change
    final saveButton = find.byType(FilledButton);
    expect(saveButton, findsOneWidget);
    expect(tester.widget<FilledButton>(saveButton).onPressed, isNull);
  });

  testWidgets(
    'retries classification without re-upload and saves only after a category',
    (tester) async {
      configureViewport(tester);
      var uploads = 0;
      var predictions = 0;
      var saves = 0;
      var savedCategory = '';
      var savedImage = '';
      await tester.pumpWidget(
        MaterialApp(
          home: AddClothingPage(
            pickImage: () async => imageA,
            uploadImage: (_) async {
              uploads++;
              return uploadedA;
            },
            classifyImage: (_) async {
              if (predictions++ == 0) throw StateError('Unavailable');
              return 'Haut';
            },
            discardImage: (_) async {},
            createClothing: (clothing) async {
              saves++;
              savedCategory = clothing.category;
              savedImage = clothing.imageUrl;
            },
            draftId: 'draft',
          ),
        ),
      );
      await tester.tap(find.text('Choisir une image'));
      await tester.pumpAndSettle();

      //change
      final save = find.byType(FilledButton);
      expect(save, findsOneWidget);

      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      expect(
        find.text('Impossible de déterminer la catégorie.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();
      expect(uploads, 1);
      expect(predictions, 2);

      Finder field(String label) => find.byWidgetPredicate(
        (widget) =>
            widget is TextField && widget.decoration?.labelText == label,
      );
      await tester.enterText(field('Titre'), 'T-shirt test');
      await tester.enterText(field('Marque'), 'Clothify');
      final price = field('Prix (DH)');
      expect(
        tester.widget<TextField>(price).keyboardType,
        TextInputType.number,
      );
      await tester.enterText(price, '4a9');
      expect(tester.widget<TextField>(price).controller?.text, '49');
      await tester.ensureVisible(price);
      final size = find.byType(DropdownButtonFormField<String>);
      await tester.ensureVisible(size);
      await tester.tap(size);
      await tester.pumpAndSettle();
      await tester.tap(find.text('M').last);
      await tester.pumpAndSettle();
      await tester.ensureVisible(save);
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(saves, 1);
      expect(savedCategory, 'Haut');
      expect(savedImage, uploadedA.url.toString());
    },
  );
}
