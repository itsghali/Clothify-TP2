import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'clothing.dart';

class ClothingProvider extends ChangeNotifier {
  ClothingProvider(this._watchClothes) {
    reload();
  }

  final Stream<List<Clothing>> Function() _watchClothes;
  StreamSubscription<List<Clothing>>? _subscription;

  List<Clothing> _items = const [];
  bool _isLoading = true;
  bool _hasError = false;

  List<Clothing> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;

  void reload() {
    _subscription?.cancel();
    _isLoading = true;
    _hasError = false;
    notifyListeners();
    _subscription = _watchClothes().listen(
      (items) {
        _items = items;
        _isLoading = false;
        _hasError = false;
        notifyListeners();
      },
      onError: (Object _) {
        _isLoading = false;
        _hasError = true;
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
