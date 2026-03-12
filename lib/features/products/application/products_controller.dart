import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product_channel_stock.dart';
import 'package:marketplace_ops/features/products/infrastructure/models/product_warehouse_seed.dart';
import 'package:marketplace_ops/features/products/infrastructure/products_repository.dart';
import 'package:marketplace_ops/shared/network/api_client_provider.dart';

class ProductsState {
  final bool isLoading;
  final List<Product> products;
  final String searchQuery;
  final String? errorMessage;

  const ProductsState({
    this.isLoading = false,
    this.products = const [],
    this.searchQuery = '',
    this.errorMessage,
  });

  ProductsState copyWith({
    bool? isLoading,
    List<Product>? products,
    String? searchQuery,
    String? errorMessage,
  }) {
    return ProductsState(
      isLoading: isLoading ?? this.isLoading,
      products: products ?? this.products,
      searchQuery: searchQuery ?? this.searchQuery,
      errorMessage: errorMessage,
    );
  }

  factory ProductsState.initial() => const ProductsState();
}

final productsRepositoryProvider = Provider<ProductsRepository>((ref) {
  final client = ref.read(apiClientProvider);
  return ProductsRepository(client);
});

final productsControllerProvider =
    StateNotifierProvider<ProductsController, ProductsState>((ref) {
      final repo = ref.read(productsRepositoryProvider);
      return ProductsController(repo);
    });

class ProductsController extends StateNotifier<ProductsState> {
  final ProductsRepository _repository;

  ProductsController(this._repository) : super(ProductsState.initial());

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final list = await _repository.fetchProducts();
      state = state.copyWith(isLoading: false, products: list);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
    }
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<bool> addProduct({
    required String name,
    required String sku,
    required double price,
    required int stock,
    List<ProductWarehouseSeed>? warehouseSeeds,
    String? barcode,
    String? category,
    String? imageUrl,
  }) async {
    try {
      final created = await _repository.createProduct(
        name: name,
        sku: sku,
        price: price,
        stock: stock,
        warehouseSeeds: warehouseSeeds,
        barcode: barcode,
        category: category,
        imageUrl: imageUrl,
      );
      state = state.copyWith(products: [created, ...state.products]);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  Future<bool> updateProduct({
    required String id,
    required String name,
    required String sku,
    required double price,
    required int stock,
    String? barcode,
    String? category,
    String? imageUrl,
    List<ProductChannelStock>? channelStocks,
  }) async {
    try {
      final updated = await _repository.updateProduct(
        id: id,
        name: name,
        sku: sku,
        price: price,
        stock: stock,
        barcode: barcode,
        category: category,
        imageUrl: imageUrl,
        channelStocks: channelStocks,
      );

      final next = state.products
          .map((p) => p.id == id ? updated : p)
          .toList(growable: false);
      state = state.copyWith(products: next);
      return true;
    } catch (e) {
      state = state.copyWith(errorMessage: e.toString());
      return false;
    }
  }

  List<Product> get filteredProducts {
    if (state.searchQuery.trim().isEmpty) return state.products;
    final q = state.searchQuery.toLowerCase();
    return state.products.where((p) {
      return p.name.toLowerCase().contains(q) ||
          p.sku.toLowerCase().contains(q) ||
          (p.barcode ?? '').toLowerCase().contains(q) ||
          (p.category ?? '').toLowerCase().contains(q);
    }).toList();
  }
}
