import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../catalogue/clothing.dart';
import 'image_draft.dart';

class AddClothingPage extends StatefulWidget {
  const AddClothingPage({
    super.key,
    required this.pickImage,
    required this.uploadImage,
    required this.classifyImage,
    required this.discardImage,
    required this.createClothing,
    required this.draftId,
    this.uploadConfigured = true,
  });

  final Future<SelectedImage?> Function() pickImage;
  final Future<UploadedImage> Function(SelectedImage) uploadImage;
  final Future<String> Function(SelectedImage) classifyImage;
  final Future<void> Function(UploadedImage) discardImage;
  final Future<void> Function(Clothing) createClothing;
  final String draftId;
  final bool uploadConfigured;

  @override
  State<AddClothingPage> createState() => _AddClothingPageState();
}

class _AddClothingPageState extends State<AddClothingPage> {
  final _title = TextEditingController();
  final _brand = TextEditingController();
  final _price = TextEditingController();
  int _imageRevision = 0;
  SelectedImage? _selected;
  UploadedImage? _uploaded;
  String? _category;
  String? _size;
  String? _imageError;
  String? _saveError;
  String? _progress;
  bool _picking = false;
  bool _saving = false;
  Clothing? _submission;

  bool get _canSave =>
      !_saving &&
      !_picking &&
      _progress == null &&
      (_submission != null ||
          (_uploaded != null &&
              _category != null &&
              _size != null &&
              _title.text.trim().isNotEmpty &&
              _brand.text.trim().isNotEmpty &&
              (int.tryParse(_price.text) ?? 0) > 0 &&
              (int.tryParse(_price.text) ?? 0) <= 9007199254740991));

  Future<void> _pick() async {
    if (_picking || _submission != null) return;
    setState(() => _picking = true);
    SelectedImage? image;
    try {
      image = await widget.pickImage();
    } catch (error) {
      debugPrint('Clothify image selection failed (${error.runtimeType}).');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Choisissez une image JPG, PNG ou WebP de 5 Mo maximum.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
    if (!mounted || image == null) return;
    final previousUpload = _uploaded;
    setState(() {
      _imageRevision++;
      _selected = image;
      _uploaded = null;
      _category = null;
      _size = null;
      _imageError = null;
    });
    if (previousUpload != null) unawaited(_discard(previousUpload));
    await _prepareImage();
  }

  Future<void> _prepareImage() async {
    final image = _selected;
    if (image == null) return;
    final revision = _imageRevision;
    bool isCurrent() => mounted && _imageRevision == revision;
    bool uploading = _uploaded == null;
    setState(() {
      _imageError = null;
      _progress = uploading ? 'Envoi de l’image…' : 'Classification…';
    });
    // Do not access State.widget after the form has been disposed.
    final discard = widget.discardImage;
    try {
      if (uploading) {
        final uploaded = await widget.uploadImage(image);
        if (!isCurrent()) {
          unawaited(_discardWith(discard, uploaded));
          return;
        }
        uploading = false;
        setState(() {
          _uploaded = uploaded;
          _progress = 'Classification…';
        });
      }
      final category = await widget.classifyImage(image);
      if (!isCurrent()) return;
      if (!clothingSizes.containsKey(category)) {
        throw const FormatException('Unexpected clothing category');
      }
      setState(() => _category = category);
    } catch (error) {
      final uploadFailure = error is ImageUploadFailure ? error : null;
      debugPrint(
        'Clothify image preparation failed '
        '(${error.runtimeType}, HTTP ${uploadFailure?.statusCode ?? 'n/a'}).',
      );
      if (isCurrent()) {
        setState(() {
          _imageError = uploading
              ? uploadFailure?.message ?? 'Impossible d’envoyer l’image.'
              : 'Impossible de déterminer la catégorie.';
        });
      }
    } finally {
      if (isCurrent()) setState(() => _progress = null);
    }
  }

  Future<void> _save() async {
    if (!_canSave) return;
    final submission =
        _submission ??
        Clothing(
          id: widget.draftId,
          imageUrl: _uploaded!.url.toString(),
          title: _title.text.trim(),
          category: _category!,
          size: _size!,
          brand: _brand.text.trim(),
          price: int.parse(_price.text),
        );
    setState(() {
      _submission = submission;
      _saving = true;
      _saveError = null;
    });
    try {
      await widget.createClothing(submission);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      debugPrint(
        'Clothify save could not be confirmed (${error.runtimeType}).',
      );
      if (mounted) {
        setState(() {
          _saveError = 'Enregistrement non confirmé. Réessayez.';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _discard(UploadedImage image) =>
      _discardWith(widget.discardImage, image);

  static Future<void> _discardWith(
    Future<void> Function(UploadedImage) discard,
    UploadedImage image,
  ) async {
    try {
      await discard(image);
    } catch (_) {
      debugPrint('Clothify could not clean up an abandoned image.');
    }
  }

  @override
  void dispose() {
    // A submitted draft may already be saved even if acknowledgement failed.
    final image = _uploaded;
    if (_submission == null && image != null) {
      unawaited(_discard(image));
    }
    for (final controller in [_title, _brand, _price]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sizes = clothingSizes[_category] ?? const <String>[];
    final editing = _submission == null;
    return PopScope(
      canPop: !_saving,
      child: Scaffold(
        appBar: AppBar(title: const Text('Ajouter un vêtement')),
        body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (_selected case final image?)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Image.memory(
                      image.bytes,
                      height: 160,
                      fit: BoxFit.contain,
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: editing && !_picking && widget.uploadConfigured
                      ? _pick
                      : null,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _selected == null
                        ? 'Choisir une image'
                        : 'Remplacer l’image',
                  ),
                ),
                if (!widget.uploadConfigured)
                  const Text(
                    'Configurez le cloud Cloudinary et son preset Unsigned.',
                  ),
                if (_progress case final progress?)
                  Semantics(liveRegion: true, child: Text(progress)),
                if (_imageError case final message?) ...[
                  Semantics(liveRegion: true, child: Text(message)),
                  TextButton(
                    onPressed: _picking ? null : _prepareImage,
                    child: const Text('Réessayer'),
                  ),
                ],
                const SizedBox(height: 16),
                TextFormField(
                  controller: _title,
                  enabled: editing,
                  maxLength: 120,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Titre'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: ValueKey(_category),
                  initialValue: _category ?? '',
                  readOnly: true,
                  decoration: const InputDecoration(labelText: 'Catégorie'),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: ValueKey(_imageRevision),
                  initialValue: _size,
                  decoration: const InputDecoration(labelText: 'Taille'),
                  items: [
                    for (final size in sizes)
                      DropdownMenuItem(value: size, child: Text(size)),
                  ],
                  onChanged: editing && sizes.isNotEmpty
                      ? (size) => setState(() => _size = size)
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _brand,
                  enabled: editing,
                  maxLength: 80,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Marque'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _price,
                  enabled: editing,
                  maxLength: 16,
                  onChanged: (_) => setState(() {}),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Prix (DH)'),
                ),
                if (_saveError case final message?)
                  Semantics(liveRegion: true, child: Text(message)),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _canSave ? _save : null,
                  child: Text(_saving ? 'Enregistrement…' : 'Valider'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
