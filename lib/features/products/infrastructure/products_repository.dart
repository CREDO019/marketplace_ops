import 'dart:convert';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/product.dart';
import 'models/product_channel_stock.dart';
import 'models/product_warehouse_seed.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class ProductsRepository {
  final ApiClient _client;

  ProductsRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<List<Product>> fetchProducts() async {
    if (_useSupabase) {
      return _fetchProductsFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      // Mock ürün listesi üretelim
      await Future.delayed(const Duration(milliseconds: 400));
      final rand = Random();
      final channels = ['Trendyol', 'Hepsiburada', 'N11', 'Amazon'];

      return List.generate(12, (i) {
        final channelStocks = channels.map((c) {
          final isActive = rand.nextBool();
          return ProductChannelStock(
            channelName: c,
            isActive: isActive,
            stock: rand.nextInt(80) + 10,
            price: 199 + rand.nextInt(800).toDouble(),
          );
        }).toList();

        final totalStock = channelStocks.fold<int>(0, (p, e) => p + e.stock);

        return Product(
          id: 'PROD-${1000 + i}',
          sku: 'SKU-${5000 + i}',
          barcode: '8690000${5000 + i}',
          name: 'Ürün ${i + 1}',
          imageUrl: null,
          category: i % 2 == 0 ? 'Elektronik' : 'Ev & Yaşam',
          totalStock: totalStock,
          basePrice: 299 + rand.nextInt(600).toDouble(),
          channelStocks: channelStocks,
        );
      });
    }

    // GERÇEK API MODE
    try {
      final response = await _client.dio.get('/products');
      final list = (response.data as List).cast<Map<String, dynamic>>();
      return list.map(Product.fromJson).toList();
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Ürünler alınamadı.';
      throw Exception(message);
    }
  }

  Future<Product> createProduct({
    required String name,
    required String sku,
    required double price,
    required int stock,
    List<ProductWarehouseSeed>? warehouseSeeds,
    String? barcode,
    String? category,
    String? imageUrl,
  }) async {
    if (_useSupabase) {
      return _createProductInSupabase(
        name: name,
        sku: sku,
        price: price,
        stock: stock,
        warehouseSeeds: warehouseSeeds,
        barcode: barcode,
        category: category,
        imageUrl: imageUrl,
      );
    }

    if (AppConfig.useMockAuth) {
      final initialStock = _resolveInitialStock(stock, warehouseSeeds);
      // Mock: yerelde listeye eklenecek ürün üret
      final newProduct = Product(
        id: 'PROD-${DateTime.now().millisecondsSinceEpoch}',
        sku: sku,
        barcode: barcode,
        name: name,
        imageUrl: imageUrl,
        category: category,
        totalStock: initialStock,
        basePrice: price,
        channelStocks: const [],
      );
      await Future.delayed(const Duration(milliseconds: 200));
      return newProduct;
    }

    try {
      final response = await _client.dio.post(
        '/products',
        data: {
          'name': name,
          'sku': sku,
          'basePrice': price,
          'totalStock': _resolveInitialStock(stock, warehouseSeeds),
          if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
          if (category != null && category.isNotEmpty) 'category': category,
          if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        },
      );
      return Product.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Ürün kaydedilemedi.';
      throw Exception(message);
    }
  }

  Future<Product> updateProduct({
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
    if (_useSupabase) {
      return _updateProductInSupabase(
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
    }

    if (AppConfig.useMockAuth) {
      final updated = Product(
        id: id,
        sku: sku,
        barcode: barcode,
        name: name,
        imageUrl: imageUrl,
        category: category,
        totalStock: stock,
        basePrice: price,
        channelStocks: channelStocks ?? const [],
      );
      await Future.delayed(const Duration(milliseconds: 200));
      return updated;
    }

    try {
      final response = await _client.dio.put(
        '/products/$id',
        data: {
          'name': name,
          'sku': sku,
          'basePrice': price,
          'totalStock': stock,
          if (barcode != null) 'barcode': barcode,
          if (category != null) 'category': category,
          if (imageUrl != null) 'imageUrl': imageUrl,
          if (channelStocks != null)
            'channelStocks': channelStocks.map(_channelStockToJson).toList(),
        },
      );
      return Product.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final message =
          e.response?.data?['message']?.toString() ?? 'Ürün güncellenemedi.';
      throw Exception(message);
    }
  }

  Future<List<Product>> _fetchProductsFromSupabase() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('products')
            .select()
            .order('created_at', ascending: false),
      );

      return rows.map(_productFromSupabaseRow).toList();
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürünleri alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase ürünleri alınamadı: $e'));
    }
  }

  Future<Product> _createProductInSupabase({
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
      final client = Supabase.instance.client;
      final initialStock = _resolveInitialStock(stock, warehouseSeeds);
      final row = await client
          .from('products')
          .insert({
            'name': name,
            'sku': sku,
            'base_price': price,
            'total_stock': initialStock,
            'channel_stocks': const [],
            if (barcode != null && barcode.isNotEmpty) 'barcode': barcode,
            if (category != null && category.isNotEmpty) 'category': category,
            if (imageUrl != null && imageUrl.isNotEmpty) 'image_url': imageUrl,
          })
          .select()
          .single();

      if (warehouseSeeds != null && warehouseSeeds.isNotEmpty) {
        await _seedWarehouseBalances(
          client: client,
          productId: row['id'].toString(),
          sku: sku,
          warehouseSeeds: warehouseSeeds,
        );
      }

      return _productFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase ürün kaydedilemedi: $e'));
    }
  }

  Future<Product> _updateProductInSupabase({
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
      final row = await Supabase.instance.client
          .from('products')
          .update({
            'name': name,
            'sku': sku,
            'base_price': price,
            'total_stock': stock,
            'barcode': barcode,
            'category': category,
            'image_url': imageUrl,
            if (channelStocks != null)
              'channel_stocks': channelStocks.map(_channelStockToJson).toList(),
          })
          .eq('id', id)
          .select()
          .single();

      return _productFromSupabaseRow(Map<String, dynamic>.from(row));
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase ürün güncellenemedi: $e'));
    }
  }

  Product _productFromSupabaseRow(Map<String, dynamic> row) {
    final normalized = <String, dynamic>{
      'id': row['id'].toString(),
      'sku': row['sku'],
      'barcode': row['barcode'],
      'name': row['name'],
      'imageUrl': row['image_url'],
      'category': row['category'],
      'totalStock': row['total_stock'],
      'basePrice': row['base_price'],
      'channelStocks': _normalizeChannelStocks(row['channel_stocks']),
    };

    return Product.fromJson(normalized);
  }

  List<Map<String, dynamic>> _normalizeChannelStocks(dynamic raw) {
    if (raw is List) {
      return raw
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }

    if (raw is String && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          return decoded
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
      } catch (_) {
        return const [];
      }
    }

    return const [];
  }

  Map<String, dynamic> _channelStockToJson(ProductChannelStock stock) {
    return {
      'channelName': stock.channelName,
      'isActive': stock.isActive,
      'stock': stock.stock,
      'price': stock.price,
    };
  }

  int _resolveInitialStock(
    int stock,
    List<ProductWarehouseSeed>? warehouseSeeds,
  ) {
    if (warehouseSeeds == null || warehouseSeeds.isEmpty) {
      return stock;
    }

    return warehouseSeeds.fold<int>(
      0,
      (sum, seed) => sum + max(seed.quantity, 0),
    );
  }

  Future<void> _seedWarehouseBalances({
    required SupabaseClient client,
    required String productId,
    required String sku,
    required List<ProductWarehouseSeed> warehouseSeeds,
  }) async {
    final warehouseIds = warehouseSeeds
        .map((seed) => seed.warehouseId)
        .where((id) => id.trim().isNotEmpty)
        .toSet()
        .toList(growable: false);

    if (warehouseIds.isEmpty) return;

    final binRows = List<Map<String, dynamic>>.from(
      await client
          .from('warehouse_bins')
          .select('id, warehouse_id, is_pickable, picking_priority')
          .inFilter('warehouse_id', warehouseIds)
          .eq('is_active', true)
          .order('is_pickable', ascending: false)
          .order('picking_priority', ascending: true),
    );

    final firstBinByWarehouse = <String, Map<String, dynamic>>{};
    for (final row in binRows) {
      final warehouseId = row['warehouse_id'].toString();
      firstBinByWarehouse.putIfAbsent(warehouseId, () => row);
    }

    final missingWarehouseIds = warehouseIds
        .where((warehouseId) => !firstBinByWarehouse.containsKey(warehouseId))
        .toList(growable: false);
    if (missingWarehouseIds.isNotEmpty) {
      throw Exception(
        AppStrings.t(
          'Seçilen depolardan en az birinde aktif lokasyon yok. Önce depo lokasyonunu oluştur.',
        ),
      );
    }

    final balanceRows = warehouseSeeds
        .map((seed) {
          final binRow = firstBinByWarehouse[seed.warehouseId]!;
          return {
            'warehouse_id': seed.warehouseId,
            'bin_id': binRow['id'],
            'product_id': productId,
            'sku': sku,
            'on_hand': max(seed.quantity, 0),
          };
        })
        .toList(growable: false);

    if (balanceRows.isNotEmpty) {
      await client.from('inventory_balances').insert(balanceRows);
    }
  }
}
