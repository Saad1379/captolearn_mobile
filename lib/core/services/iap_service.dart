import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class IAPService {
  static final IAPService _instance = IAPService._internal();
  factory IAPService() => _instance;
  IAPService._internal();

  final InAppPurchase _iap = InAppPurchase.instance;
  bool _available = true;
  List<ProductDetails> _products = [];
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  // Product IDs
  final Set<String> _kIds = {'pro_annual'};

  bool get isAvailable => _available;
  List<ProductDetails> get products => _products;

  // Callback for purchase updates
  Function(PurchaseStatus)? onPurchaseUpdate;

  Future<void> initialize() async {
    _available = await _iap.isAvailable();
    if (!_available) {
      debugPrint("IAP not available");
      return;
    }

    // Listen to purchase updates
    final purchaseUpdated = _iap.purchaseStream;
    _subscription = purchaseUpdated.listen(
      (purchaseDetailsList) {
        _listenToPurchaseUpdated(purchaseDetailsList);
      },
      onDone: () {
        _subscription?.cancel();
      },
      onError: (error) {
        debugPrint("IAP Error: $error");
      },
    );

    await _loadProducts();
  }

  Future<void> _loadProducts() async {
    ProductDetailsResponse response = await _iap.queryProductDetails(_kIds);
    if (response.notFoundIDs.isNotEmpty) {
      // Handle the error, but for now just log it
      debugPrint("Products not found: ${response.notFoundIDs}");
    }
    _products = response.productDetails;
    debugPrint("Loaded products: ${_products.length}");
  }

  Future<void> buyProAnnual() async {
    if (_products.isEmpty) {
      debugPrint('No products available');
      throw Exception('No products available. Make sure the app is uploaded to Play Console and products are configured.');
    }
    
    ProductDetails? productDetails;
    for (final product in _products) {
      if (product.id == 'pro_annual') {
        productDetails = product;
        break;
      }
    }
    
    if (productDetails == null) {
      debugPrint('Package not found. Available: ${_products.map((p) => p.id).toList()}');
      throw Exception('Package not found. Available products: ${_products.map((p) => p.id).join(", ")}');
    }

    final PurchaseParam purchaseParam = PurchaseParam(
      productDetails: productDetails,
    );
    
    debugPrint('Initiating purchase for: ${productDetails.id}');
    await _iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  void _listenToPurchaseUpdated(List<PurchaseDetails> purchaseDetailsList) {
    for (final PurchaseDetails purchaseDetails in purchaseDetailsList) {
      if (purchaseDetails.status == PurchaseStatus.pending) {
        // Show pending UI
        onPurchaseUpdate?.call(PurchaseStatus.pending);
      } else {
        if (purchaseDetails.status == PurchaseStatus.error) {
          // Handle error
          onPurchaseUpdate?.call(PurchaseStatus.error);
        } else if (purchaseDetails.status == PurchaseStatus.purchased ||
            purchaseDetails.status == PurchaseStatus.restored) {
          // Verify and deliver product via backend in real app
          // For this MVP, we acknowledge locally
          if (purchaseDetails.pendingCompletePurchase) {
            _iap.completePurchase(purchaseDetails);
          }
          onPurchaseUpdate?.call(PurchaseStatus.purchased);
        }
      }
    }
  }

  void dispose() {
    _subscription?.cancel();
  }
}
