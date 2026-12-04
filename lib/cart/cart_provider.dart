import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'cart_entry.dart';

class CartProvider extends ChangeNotifier {
  CartProvider(Stream<List<CartEntry>> entries, this._removeEntry) {
    _subscription = entries.listen(
      (entries) {
        _entries = entries;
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

  final Future<void> Function(String cartItemId) _removeEntry;
  late final StreamSubscription<List<CartEntry>> _subscription;
  final Set<String> _removingIds = {};
  List<CartEntry> _entries = const [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _disposed = false;

  List<CartEntry> get entries => _entries;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  bool isRemoving(String cartItemId) => _removingIds.contains(cartItemId);

  Future<void> remove(String cartItemId) async {
    if (!_removingIds.add(cartItemId)) return;
    notifyListeners();
    try {
      await _removeEntry(cartItemId);
    } finally {
      _removingIds.remove(cartItemId);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}
