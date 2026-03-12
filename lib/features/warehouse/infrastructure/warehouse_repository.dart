import 'dart:math';

import 'package:dio/dio.dart';
import 'package:marketplace_ops/core/config/app_config.dart';
import 'package:marketplace_ops/shared/network/api_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/picking_task.dart';
import 'models/product_warehouse_stock.dart';
import 'models/stock_movement.dart';
import 'models/stock_count_session.dart';
import 'models/warehouse_overview.dart';
import 'package:marketplace_ops/core/localization/app_strings.dart';

class WarehouseRepository {
  final ApiClient _client;

  WarehouseRepository(this._client);

  bool get _useSupabase => AppConfig.shouldUseSupabaseAuth;

  Future<List<WarehouseOverview>> fetchWarehouseOverview() async {
    if (_useSupabase) {
      return _fetchWarehouseOverviewFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 280));
      return const [
        WarehouseOverview(
          id: 'wh-ist',
          code: 'IST-ESN',
          name: 'İstanbul Esenyurt Fulfillment',
          warehouseType: 'fulfillment',
          city: 'İstanbul',
          country: 'Türkiye',
          address: 'Esenyurt OSB, 3. Cadde No:24',
          isActive: true,
          isDefault: true,
          priority: 10,
          binCount: 2,
          productCount: 2,
          lowStockCount: 1,
          transferInFlightCount: 1,
          openPurchaseCount: 0,
          onHand: 15,
          available: 13,
          reserved: 2,
          inbound: 0,
          outbound: 0,
          damaged: 0,
          bins: [
            WarehouseBinOverview(
              id: 'bin-ist-pick',
              code: 'IST-ESN-PICK-01',
              name: 'Toplama Rafı',
              zone: 'PICK',
              isPickable: true,
            ),
            WarehouseBinOverview(
              id: 'bin-ist-bulk',
              code: 'IST-ESN-BULK-01',
              name: 'Ana Stok Alanı',
              zone: 'BULK',
              isPickable: true,
            ),
          ],
        ),
        WarehouseOverview(
          id: 'wh-ank',
          code: 'ANK-CNK',
          name: 'Ankara Çankaya Bölge Deposu',
          warehouseType: 'fulfillment',
          city: 'Ankara',
          country: 'Türkiye',
          address: 'Çankaya Lojistik Merkezi, Blok B',
          isActive: true,
          isDefault: false,
          priority: 20,
          binCount: 2,
          productCount: 2,
          lowStockCount: 0,
          transferInFlightCount: 1,
          openPurchaseCount: 1,
          onHand: 18,
          available: 18,
          reserved: 0,
          inbound: 6,
          outbound: 0,
          damaged: 0,
          bins: [
            WarehouseBinOverview(
              id: 'bin-ank-pick',
              code: 'ANK-CNK-PICK-01',
              name: 'Toplama Rafı',
              zone: 'PICK',
              isPickable: true,
            ),
            WarehouseBinOverview(
              id: 'bin-ank-bulk',
              code: 'ANK-CNK-BULK-01',
              name: 'Ana Stok Alanı',
              zone: 'BULK',
              isPickable: true,
            ),
          ],
        ),
      ];
    }

    throw Exception(AppStrings.t('Depo özeti alınamadı.'));
  }

  Future<WarehouseOverview> createWarehouse({
    required String code,
    required String name,
    required String warehouseType,
    String city = '',
    String country = 'Türkiye',
    String address = '',
    bool isDefault = false,
  }) async {
    if (_useSupabase) {
      return _createWarehouseInSupabase(
        code: code,
        name: name,
        warehouseType: warehouseType,
        city: city,
        country: country,
        address: address,
        isDefault: isDefault,
      );
    }

    if (AppConfig.useMockAuth) {
      return _createWarehouseInMock(
        code: code,
        name: name,
        warehouseType: warehouseType,
        city: city,
        country: country,
        address: address,
        isDefault: isDefault,
      );
    }

    throw Exception(AppStrings.t('Depo kaydedilemedi.'));
  }

  Future<List<ProductWarehouseStock>> fetchProductWarehouseStocks(
    String productId,
  ) async {
    if (_useSupabase) {
      return _fetchProductWarehouseStocksFromSupabase(productId);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 220));
      return const [
        ProductWarehouseStock(
          warehouseId: 'wh-ist',
          warehouseCode: 'IST-ESN',
          warehouseName: 'İstanbul Esenyurt Fulfillment',
          warehouseType: 'fulfillment',
          city: 'İstanbul',
          isDefault: true,
          isActive: true,
          onHand: 15,
          available: 13,
          reserved: 2,
          inbound: 0,
          outbound: 0,
          damaged: 0,
          safetyStock: 2,
          reorderPoint: 6,
          reorderQty: 12,
          lastCountedAt: null,
          bins: [
            ProductBinStock(
              id: 'bin-ist-pick',
              code: 'IST-ESN-PICK-01',
              name: 'Toplama Rafı',
              zone: 'PICK',
              isPickable: true,
              onHand: 7,
              available: 5,
              reserved: 2,
              inbound: 0,
              outbound: 0,
              damaged: 0,
            ),
            ProductBinStock(
              id: 'bin-ist-bulk',
              code: 'IST-ESN-BULK-01',
              name: 'Ana Stok Alanı',
              zone: 'BULK',
              isPickable: true,
              onHand: 8,
              available: 8,
              reserved: 0,
              inbound: 0,
              outbound: 0,
              damaged: 0,
            ),
          ],
        ),
      ];
    }

    return const [];
  }

  Future<bool> hasStructuredInventory(String productId) async {
    if (!_useSupabase) return false;

    try {
      final rows = await Supabase.instance.client
          .from('inventory_balances')
          .select('id')
          .eq('product_id', productId)
          .limit(1);

      return (rows as List).isNotEmpty;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün depo stokları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün depo stokları alınamadı: $e'),
      );
    }
  }

  Future<int> applyStructuredStockAdjustment({
    required String productId,
    required String sku,
    required int quantity,
    required String source,
    String? note,
  }) async {
    if (!_useSupabase || quantity == 0) {
      return 0;
    }

    try {
      final client = Supabase.instance.client;
      final balanceRows = List<Map<String, dynamic>>.from(
        await client
            .from('inventory_balances')
            .select('id, warehouse_id, bin_id, on_hand, available')
            .eq('product_id', productId),
      );

      final defaultWarehouseId = await _resolveDefaultWarehouseId();
      final movementRows = <Map<String, dynamic>>[];

      if (quantity > 0) {
        Map<String, dynamic>? target = _preferredBalanceRow(
          balanceRows,
          defaultWarehouseId,
        );

        if (target == null) {
          final targetLocation = await _resolveDefaultWarehouseBin(
            defaultWarehouseId,
          );

          final inserted = await client
              .from('inventory_balances')
              .insert({
                'product_id': productId,
                'sku': sku,
                'warehouse_id': targetLocation.$1,
                'bin_id': targetLocation.$2,
                'on_hand': quantity,
              })
              .select('id, warehouse_id, bin_id, on_hand')
              .single();

          movementRows.add({
            'product_id': productId,
            'warehouse_id': inserted['warehouse_id'],
            'bin_id': inserted['bin_id'],
            'type': 'adjustment',
            'quantity': quantity,
            'source': source,
            if (note != null && note.isNotEmpty) 'note': note,
            'reference_type': 'manual_adjustment',
            'reference_id': productId,
            'balance_after': _asInt(inserted['on_hand']),
          });
        } else {
          final newOnHand = _asInt(target['on_hand']) + quantity;
          await client
              .from('inventory_balances')
              .update({'on_hand': newOnHand})
              .eq('id', target['id']);

          movementRows.add({
            'product_id': productId,
            'warehouse_id': target['warehouse_id'],
            'bin_id': target['bin_id'],
            'type': 'adjustment',
            'quantity': quantity,
            'source': source,
            if (note != null && note.isNotEmpty) 'note': note,
            'reference_type': 'manual_adjustment',
            'reference_id': productId,
            'balance_after': newOnHand,
          });
        }
      } else {
        final requested = quantity.abs();
        final totalOnHand = balanceRows.fold<int>(
          0,
          (sum, row) => sum + _asInt(row['on_hand']),
        );

        if (totalOnHand < requested) {
          throw Exception(AppStrings.t('Yeterli depo stoğu bulunamadı.'));
        }

        final rows = [...balanceRows]
          ..sort((a, b) {
            final aDefault = a['warehouse_id'] == defaultWarehouseId ? 1 : 0;
            final bDefault = b['warehouse_id'] == defaultWarehouseId ? 1 : 0;
            if (aDefault != bDefault) return bDefault.compareTo(aDefault);
            return _asInt(b['on_hand']).compareTo(_asInt(a['on_hand']));
          });

        var remaining = requested;
        for (final row in rows) {
          if (remaining <= 0) break;
          final currentOnHand = _asInt(row['on_hand']);
          if (currentOnHand <= 0) continue;

          final delta = min(currentOnHand, remaining);
          final newOnHand = currentOnHand - delta;

          await client
              .from('inventory_balances')
              .update({'on_hand': newOnHand})
              .eq('id', row['id']);

          movementRows.add({
            'product_id': productId,
            'warehouse_id': row['warehouse_id'],
            'bin_id': row['bin_id'],
            'type': 'adjustment',
            'quantity': -delta,
            'source': source,
            if (note != null && note.isNotEmpty) 'note': note,
            'reference_type': 'manual_adjustment',
            'reference_id': productId,
            'balance_after': newOnHand,
          });

          remaining -= delta;
        }
      }

      if (movementRows.isNotEmpty) {
        await client.from('stock_movements').insert(movementRows);
      }

      final updatedRows = List<Map<String, dynamic>>.from(
        await client
            .from('inventory_balances')
            .select('on_hand')
            .eq('product_id', productId),
      );

      return updatedRows.fold<int>(
        0,
        (sum, row) => sum + _asInt(row['on_hand']),
      );
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t(
          'Supabase yapılandırılmış stok güncellenemedi: ${e.message}',
        ),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase yapılandırılmış stok güncellenemedi: $e'),
      );
    }
  }

  Future<void> savePickingProgress({
    required String taskId,
    required List<PickingItem> items,
  }) async {
    if (_useSupabase) {
      return _savePickingProgressInSupabase(taskId: taskId, items: items);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 180));
      return;
    }

    throw Exception(AppStrings.t('Toplama görevi güncellenemedi.'));
  }

  Future<StockCountSession> fetchStockCountSession() async {
    if (_useSupabase) {
      return _fetchStockCountSessionFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 220));
      return const StockCountSession(
        id: null,
        countNo: 'CC-LIVE',
        warehouseId: 'wh-ist',
        warehouseName: 'İstanbul Esenyurt Fulfillment',
        binId: 'bin-ist-pick',
        binName: 'Toplama Rafı',
        status: 'counting',
        lines: [
          StockCountLine(
            id: 'count-line-1',
            balanceId: 'balance-1',
            productId: '1',
            sku: 'SKU-9001',
            barcode: '86900009001',
            productName: 'Demo Ürün A',
            warehouseId: 'wh-ist',
            warehouseName: 'İstanbul Esenyurt Fulfillment',
            binId: 'bin-ist-pick',
            location: 'IST-ESN-PICK-01',
            expectedQty: 7,
            countedQty: 7,
            note: null,
          ),
          StockCountLine(
            id: 'count-line-2',
            balanceId: 'balance-2',
            productId: '2',
            sku: 'SKU-9002',
            barcode: '86900009002',
            productName: 'Demo Ürün B',
            warehouseId: 'wh-ist',
            warehouseName: 'İstanbul Esenyurt Fulfillment',
            binId: 'bin-ist-pick',
            location: 'IST-ESN-PICK-01',
            expectedQty: 8,
            countedQty: 8,
            note: null,
          ),
        ],
      );
    }

    throw Exception(AppStrings.t('Stok sayım verisi alınamadı.'));
  }

  Future<StockCountSession> saveStockCountSession(
    StockCountSession session,
  ) async {
    if (_useSupabase) {
      return _saveStockCountSessionInSupabase(session);
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 220));
      return session;
    }

    throw Exception(AppStrings.t('Stok sayımı kaydedilemedi.'));
  }

  Future<List<PickingTask>> fetchPickingQueue() async {
    if (_useSupabase) {
      return _fetchPickingQueueFromSupabase();
    }

    if (AppConfig.useMockAuth) {
      // MOCK veri
      await Future.delayed(const Duration(milliseconds: 500));
      final now = DateTime.now();
      final rand = Random();

      List<PickingTask> tasks = [];

      for (int i = 0; i < 5; i++) {
        final priority = i == 0
            ? PickingPriority.urgent
            : (i == 1 ? PickingPriority.high : PickingPriority.normal);

        final status = i == 0
            ? PickingStatus.inProgress
            : PickingStatus.pending;

        final items = List.generate(3 + rand.nextInt(3), (index) {
          final qty = 1 + rand.nextInt(5);
          return PickingItem(
            id: 'itm-${i + 1}-$index',
            productName: 'Kitap ${i + 1} - $index',
            sku: 'SKU-${1000 + i * 10 + index}',
            location: 'A-${1 + i}-${10 + index}',
            requestedQty: qty,
            pickedQty: status == PickingStatus.completed ? qty : 0,
          );
        });

        final totalQty = items.fold<int>(0, (p, e) => p + e.requestedQty);

        tasks.add(
          PickingTask(
            id: 'pick-${7000 + i}',
            orderId: '#${7000 + i}',
            channelName: i.isEven ? 'Trendyol' : 'N11',
            customerName: 'Müşteri ${i + 1}',
            totalLines: items.length,
            totalQuantity: totalQty,
            status: status,
            priority: priority,
            assignedTo: i == 0 ? 'Depo Kullanıcısı' : null,
            createdAt: now.subtract(Duration(minutes: i * 12)),
            dueAt: now.add(Duration(minutes: 60 - i * 5)),
            items: items,
          ),
        );
      }

      return tasks;
    }

    try {
      final response = await _client.dio.get('/warehouse/picking-tasks');
      final list = (response.data as List).cast<Map<String, dynamic>>();
      return list.map(PickingTask.fromJson).toList();
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          'Toplama kuyruğu alınamadı.';
      throw Exception(msg);
    }
  }

  Future<List<StockMovement>> fetchStockMovements(String productId) async {
    if (_useSupabase) {
      return _fetchStockMovementsFromSupabase(productId);
    }

    if (AppConfig.useMockAuth) {
      // MOCK veri
      await Future.delayed(const Duration(milliseconds: 400));
      final now = DateTime.now();

      return [
        StockMovement(
          id: 'm1',
          productId: productId,
          type: StockMovementType.inbound,
          quantity: 50,
          source: 'Satın alma – PO-1001',
          createdAt: now.subtract(const Duration(days: 5)),
          note: 'Tedarikçi girişi',
        ),
        StockMovement(
          id: 'm2',
          productId: productId,
          type: StockMovementType.sale,
          quantity: -3,
          source: 'Sipariş #70001 · Trendyol',
          createdAt: now.subtract(const Duration(days: 3, hours: 2)),
        ),
        StockMovement(
          id: 'm3',
          productId: productId,
          type: StockMovementType.sale,
          quantity: -2,
          source: 'Sipariş #70002 · N11',
          createdAt: now.subtract(const Duration(days: 2, hours: 1)),
        ),
        StockMovement(
          id: 'm4',
          productId: productId,
          type: StockMovementType.returnInbound,
          quantity: 1,
          source: 'İade #R-123',
          createdAt: now.subtract(const Duration(days: 1, hours: 4)),
          note: 'Hasarlı kutu, ürün sağlam.',
        ),
        StockMovement(
          id: 'm5',
          productId: productId,
          type: StockMovementType.adjustment,
          quantity: -1,
          source: 'Stok sayım',
          createdAt: now.subtract(const Duration(hours: 10)),
          note: '1 adet eksik bulundu.',
        ),
      ];
    }

    try {
      final response = await _client.dio.get(
        '/warehouse/stock-movements',
        queryParameters: {'productId': productId},
      );
      final list = (response.data as List).cast<Map<String, dynamic>>();
      return list.map(StockMovement.fromJson).toList();
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          'Stok hareketleri alınamadı.';
      throw Exception(msg);
    }
  }

  Future<void> recordStockAdjustment({
    required String productId,
    required int quantity,
    required String source,
    String? note,
  }) async {
    if (quantity == 0) return;

    if (_useSupabase) {
      return _recordStockAdjustmentInSupabase(
        productId: productId,
        quantity: quantity,
        source: source,
        note: note,
      );
    }

    if (AppConfig.useMockAuth) {
      await Future.delayed(const Duration(milliseconds: 180));
      return;
    }

    try {
      await _client.dio.post(
        '/warehouse/stock-movements',
        data: {
          'productId': productId,
          'type': 'adjustment',
          'quantity': quantity,
          'source': source,
          if (note != null && note.isNotEmpty) 'note': note,
        },
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message']?.toString() ??
          'Stok hareketi kaydedilemedi.';
      throw Exception(msg);
    }
  }

  Future<List<PickingTask>> _fetchPickingQueueFromSupabase() async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('picking_tasks')
            .select()
            .order('created_at', ascending: false),
      );

      final tasks = await Future.wait(
        rows.map((taskRow) async {
          final taskId = (taskRow['id'] ?? '').toString();
          final itemRows = List<Map<String, dynamic>>.from(
            await Supabase.instance.client
                .from('picking_items')
                .select()
                .eq('task_id', taskId)
                .order('line_no', ascending: true),
          );

          return _taskFromSupabase(taskRow, itemRows);
        }),
      );

      return tasks;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase toplama kuyruğu alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase toplama kuyruğu alınamadı: $e'));
    }
  }

  Future<List<StockMovement>> _fetchStockMovementsFromSupabase(
    String productId,
  ) async {
    try {
      final rows = List<Map<String, dynamic>>.from(
        await Supabase.instance.client
            .from('stock_movements')
            .select()
            .eq('product_id', productId)
            .order('created_at', ascending: false),
      );

      return rows.map(_movementFromSupabase).toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase stok hareketleri alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase stok hareketleri alınamadı: $e'));
    }
  }

  Future<void> _recordStockAdjustmentInSupabase({
    required String productId,
    required int quantity,
    required String source,
    String? note,
  }) async {
    try {
      await Supabase.instance.client.from('stock_movements').insert({
        'product_id': productId,
        'type': 'adjustment',
        'quantity': quantity,
        'source': source,
        if (note != null && note.isNotEmpty) 'note': note,
      });
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase stok hareketi kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase stok hareketi kaydedilemedi: $e'));
    }
  }

  Future<void> _savePickingProgressInSupabase({
    required String taskId,
    required List<PickingItem> items,
  }) async {
    try {
      final client = Supabase.instance.client;
      for (final item in items) {
        await client
            .from('picking_items')
            .update({'picked_qty': item.pickedQty})
            .eq('id', item.id);
      }

      final pickedTotal = items.fold<int>(
        0,
        (sum, item) => sum + item.pickedQty,
      );
      final requestedTotal = items.fold<int>(
        0,
        (sum, item) => sum + item.requestedQty,
      );
      final nextStatus = pickedTotal == 0
          ? 'pending'
          : pickedTotal >= requestedTotal
          ? 'completed'
          : 'in_progress';

      await client
          .from('picking_tasks')
          .update({'status': nextStatus})
          .eq('id', taskId);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase toplama görevi güncellenemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase toplama görevi güncellenemedi: $e'),
      );
    }
  }

  PickingTask _taskFromSupabase(
    Map<String, dynamic> row,
    List<Map<String, dynamic>> itemRows,
  ) {
    final items = itemRows.map(_itemFromSupabase).toList(growable: false);

    return PickingTask(
      id: (row['id'] ?? '').toString(),
      orderId: (row['order_id'] ?? '').toString(),
      channelName: (row['channel_name'] ?? '').toString(),
      customerName: (row['customer_name'] ?? '').toString(),
      totalLines: _asInt(row['total_lines']),
      totalQuantity: _asInt(row['total_quantity']),
      status: _statusFromDb((row['status'] ?? '').toString()),
      priority: _priorityFromDb((row['priority'] ?? '').toString()),
      assignedTo: row['assigned_to']?.toString(),
      createdAt: _asDate(row['created_at']) ?? DateTime.now(),
      dueAt: _asDate(row['due_at']),
      items: items,
    );
  }

  PickingItem _itemFromSupabase(Map<String, dynamic> row) {
    return PickingItem(
      id: (row['id'] ?? '').toString(),
      productName: (row['product_name'] ?? '').toString(),
      sku: (row['sku'] ?? '').toString(),
      location: (row['location'] ?? '').toString(),
      requestedQty: _asInt(row['requested_qty']),
      pickedQty: _asInt(row['picked_qty']),
    );
  }

  StockMovement _movementFromSupabase(Map<String, dynamic> row) {
    return StockMovement(
      id: (row['id'] ?? '').toString(),
      productId: (row['product_id'] ?? '').toString(),
      type: _movementTypeFromDb((row['type'] ?? '').toString()),
      quantity: _asInt(row['quantity']),
      source: (row['source'] ?? '').toString(),
      createdAt: _asDate(row['created_at']) ?? DateTime.now(),
      note: row['note']?.toString(),
    );
  }

  Future<List<WarehouseOverview>> _fetchWarehouseOverviewFromSupabase() async {
    try {
      final client = Supabase.instance.client;
      final warehouseRows = List<Map<String, dynamic>>.from(
        await client
            .from('warehouses')
            .select()
            .order('is_default', ascending: false)
            .order('priority', ascending: true)
            .order('created_at', ascending: true),
      );

      if (warehouseRows.isEmpty) return const [];

      final warehouseIds = warehouseRows
          .map((row) => row['id'].toString())
          .toList(growable: false);

      final binRows = List<Map<String, dynamic>>.from(
        await client
            .from('warehouse_bins')
            .select()
            .inFilter('warehouse_id', warehouseIds),
      );

      final balanceRows = List<Map<String, dynamic>>.from(
        await client
            .from('inventory_balances')
            .select(
              'warehouse_id, product_id, on_hand, reserved, inbound, outbound, damaged, available, reorder_point',
            )
            .inFilter('warehouse_id', warehouseIds),
      );

      final transferRows = List<Map<String, dynamic>>.from(
        await client
            .from('transfer_orders')
            .select('source_warehouse_id, destination_warehouse_id, status')
            .inFilter('status', ['requested', 'picking', 'shipped']),
      );

      final purchaseRows = List<Map<String, dynamic>>.from(
        await client
            .from('purchase_orders')
            .select('warehouse_id, status')
            .inFilter('status', ['approved', 'partially_received']),
      );

      final binsByWarehouse = <String, List<WarehouseBinOverview>>{};
      for (final row in binRows) {
        final warehouseId = row['warehouse_id'].toString();
        binsByWarehouse
            .putIfAbsent(warehouseId, () => [])
            .add(
              WarehouseBinOverview(
                id: row['id'].toString(),
                code: (row['code'] ?? '').toString(),
                name: (row['name'] ?? '').toString(),
                zone: (row['zone'] ?? '').toString(),
                isPickable: _asBool(row['is_pickable']),
              ),
            );
      }

      return warehouseRows
          .map((warehouseRow) {
            final warehouseId = warehouseRow['id'].toString();
            final warehouseBalances = balanceRows
                .where((row) => row['warehouse_id'].toString() == warehouseId)
                .toList(growable: false);

            final productIds = <String>{};
            final lowStockProducts = <String>{};
            var onHand = 0;
            var available = 0;
            var reserved = 0;
            var inbound = 0;
            var outbound = 0;
            var damaged = 0;

            for (final row in warehouseBalances) {
              final productId = row['product_id'].toString();
              productIds.add(productId);
              final rowAvailable = row['available'] == null
                  ? max(
                      _asInt(row['on_hand']) -
                          _asInt(row['reserved']) -
                          _asInt(row['outbound']) -
                          _asInt(row['damaged']),
                      0,
                    )
                  : _asInt(row['available']);
              if (_asInt(row['reorder_point']) > 0 &&
                  rowAvailable <= _asInt(row['reorder_point'])) {
                lowStockProducts.add(productId);
              }

              onHand += _asInt(row['on_hand']);
              available += rowAvailable;
              reserved += _asInt(row['reserved']);
              inbound += _asInt(row['inbound']);
              outbound += _asInt(row['outbound']);
              damaged += _asInt(row['damaged']);
            }

            final transferCount = transferRows.where((row) {
              final sourceId = row['source_warehouse_id']?.toString();
              final destinationId = row['destination_warehouse_id']?.toString();
              return sourceId == warehouseId || destinationId == warehouseId;
            }).length;

            final openPurchaseCount = purchaseRows
                .where((row) => row['warehouse_id']?.toString() == warehouseId)
                .length;

            final bins =
                <WarehouseBinOverview>[
                  ...(binsByWarehouse[warehouseId] ??
                      const <WarehouseBinOverview>[]),
                ]..sort((a, b) {
                  if (a.isPickable != b.isPickable) {
                    return b.isPickable ? 1 : -1;
                  }
                  return a.code.compareTo(b.code);
                });

            return WarehouseOverview(
              id: warehouseId,
              code: (warehouseRow['code'] ?? '').toString(),
              name: (warehouseRow['name'] ?? '').toString(),
              warehouseType: (warehouseRow['warehouse_type'] ?? '').toString(),
              city: (warehouseRow['city'] ?? '').toString(),
              country: (warehouseRow['country'] ?? '').toString(),
              address: (warehouseRow['address'] ?? '').toString(),
              isActive: _asBool(warehouseRow['is_active']),
              isDefault: _asBool(warehouseRow['is_default']),
              priority: _asInt(warehouseRow['priority']),
              binCount: bins.length,
              productCount: productIds.length,
              lowStockCount: lowStockProducts.length,
              transferInFlightCount: transferCount,
              openPurchaseCount: openPurchaseCount,
              onHand: onHand,
              available: available,
              reserved: reserved,
              inbound: inbound,
              outbound: outbound,
              damaged: damaged,
              bins: bins,
            );
          })
          .toList(growable: false);
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase depo özeti alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase depo özeti alınamadı: $e'));
    }
  }

  Future<WarehouseOverview> _createWarehouseInSupabase({
    required String code,
    required String name,
    required String warehouseType,
    required String city,
    required String country,
    required String address,
    required bool isDefault,
  }) async {
    try {
      final client = Supabase.instance.client;
      final normalizedCode = _normalizeWarehouseCode(code);

      if (isDefault) {
        await client
            .from('warehouses')
            .update({'is_default': false})
            .eq('is_default', true);
      }

      final warehouseRow = Map<String, dynamic>.from(
        await client
            .from('warehouses')
            .insert({
              'code': normalizedCode,
              'name': name.trim(),
              'warehouse_type': warehouseType.trim(),
              'city': city.trim(),
              'country': country.trim().isEmpty ? 'Türkiye' : country.trim(),
              'address': address.trim(),
              'is_active': true,
              'is_default': isDefault,
            })
            .select()
            .single(),
      );

      final binRow = Map<String, dynamic>.from(
        await client
            .from('warehouse_bins')
            .insert({
              'warehouse_id': warehouseRow['id'],
              'code': _primaryBinCodeFor(normalizedCode),
              'name': 'Ana Lokasyon',
              'zone': 'MAIN',
              'is_active': true,
              'is_pickable': true,
              'picking_priority': 10,
            })
            .select()
            .single(),
      );

      return _overviewFromCreatedWarehouse(
        warehouseRow: warehouseRow,
        binRow: binRow,
      );
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase depo kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase depo kaydedilemedi: $e'));
    }
  }

  WarehouseOverview _createWarehouseInMock({
    required String code,
    required String name,
    required String warehouseType,
    required String city,
    required String country,
    required String address,
    required bool isDefault,
  }) {
    final normalizedCode = _normalizeWarehouseCode(code);
    final id = 'wh-${DateTime.now().millisecondsSinceEpoch}';
    final binId = 'bin-${DateTime.now().microsecondsSinceEpoch}';

    return WarehouseOverview(
      id: id,
      code: normalizedCode,
      name: name.trim(),
      warehouseType: warehouseType.trim(),
      city: city.trim(),
      country: country.trim().isEmpty ? 'Türkiye' : country.trim(),
      address: address.trim(),
      isActive: true,
      isDefault: isDefault,
      priority: 100,
      binCount: 1,
      productCount: 0,
      lowStockCount: 0,
      transferInFlightCount: 0,
      openPurchaseCount: 0,
      onHand: 0,
      available: 0,
      reserved: 0,
      inbound: 0,
      outbound: 0,
      damaged: 0,
      bins: [
        WarehouseBinOverview(
          id: binId,
          code: _primaryBinCodeFor(normalizedCode),
          name: 'Ana Lokasyon',
          zone: 'MAIN',
          isPickable: true,
        ),
      ],
    );
  }

  Future<List<ProductWarehouseStock>> _fetchProductWarehouseStocksFromSupabase(
    String productId,
  ) async {
    try {
      final client = Supabase.instance.client;
      final balanceRows = List<Map<String, dynamic>>.from(
        await client
            .from('inventory_balances')
            .select()
            .eq('product_id', productId)
            .order('available', ascending: false),
      );

      if (balanceRows.isEmpty) return const [];

      final warehouseIds = balanceRows
          .map((row) => row['warehouse_id'].toString())
          .toSet()
          .toList(growable: false);
      final binIds = balanceRows
          .map((row) => row['bin_id'].toString())
          .toSet()
          .toList(growable: false);

      final warehouseRows = List<Map<String, dynamic>>.from(
        await client.from('warehouses').select().inFilter('id', warehouseIds),
      );
      final binRows = List<Map<String, dynamic>>.from(
        await client.from('warehouse_bins').select().inFilter('id', binIds),
      );

      final warehousesById = {
        for (final row in warehouseRows) row['id'].toString(): row,
      };
      final binsById = {for (final row in binRows) row['id'].toString(): row};

      final grouped = <String, List<Map<String, dynamic>>>{};
      for (final row in balanceRows) {
        final warehouseId = row['warehouse_id'].toString();
        grouped.putIfAbsent(warehouseId, () => []).add(row);
      }

      final result =
          grouped.entries
              .map((entry) {
                final warehouseRow =
                    warehousesById[entry.key] ?? <String, dynamic>{};
                final rows = entry.value;
                final bins =
                    rows
                        .map((row) {
                          final binRow =
                              binsById[row['bin_id'].toString()] ??
                              <String, dynamic>{};
                          final available = row['available'] == null
                              ? max(
                                  _asInt(row['on_hand']) -
                                      _asInt(row['reserved']) -
                                      _asInt(row['outbound']) -
                                      _asInt(row['damaged']),
                                  0,
                                )
                              : _asInt(row['available']);

                          return ProductBinStock(
                            id: row['bin_id'].toString(),
                            code: (binRow['code'] ?? '').toString(),
                            name: (binRow['name'] ?? '').toString(),
                            zone: (binRow['zone'] ?? '').toString(),
                            isPickable: _asBool(binRow['is_pickable']),
                            onHand: _asInt(row['on_hand']),
                            available: available,
                            reserved: _asInt(row['reserved']),
                            inbound: _asInt(row['inbound']),
                            outbound: _asInt(row['outbound']),
                            damaged: _asInt(row['damaged']),
                          );
                        })
                        .toList(growable: false)
                      ..sort((a, b) {
                        if (a.isPickable != b.isPickable) {
                          return b.isPickable ? 1 : -1;
                        }
                        return a.code.compareTo(b.code);
                      });

                final onHand = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['on_hand']),
                );
                final available = rows.fold<int>(
                  0,
                  (sum, row) =>
                      sum +
                      (row['available'] == null
                          ? max(
                              _asInt(row['on_hand']) -
                                  _asInt(row['reserved']) -
                                  _asInt(row['outbound']) -
                                  _asInt(row['damaged']),
                              0,
                            )
                          : _asInt(row['available'])),
                );
                final reserved = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['reserved']),
                );
                final inbound = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['inbound']),
                );
                final outbound = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['outbound']),
                );
                final damaged = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['damaged']),
                );
                final reorderPoint = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['reorder_point']),
                );
                final reorderQty = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['reorder_qty']),
                );
                final safetyStock = rows.fold<int>(
                  0,
                  (sum, row) => sum + _asInt(row['safety_stock']),
                );

                DateTime? lastCountedAt;
                for (final row in rows) {
                  final date = _asDate(row['last_counted_at']);
                  if (date != null &&
                      (lastCountedAt == null || date.isAfter(lastCountedAt))) {
                    lastCountedAt = date;
                  }
                }

                return ProductWarehouseStock(
                  warehouseId: entry.key,
                  warehouseCode: (warehouseRow['code'] ?? '').toString(),
                  warehouseName: (warehouseRow['name'] ?? '').toString(),
                  warehouseType: (warehouseRow['warehouse_type'] ?? '')
                      .toString(),
                  city: (warehouseRow['city'] ?? '').toString(),
                  isDefault: _asBool(warehouseRow['is_default']),
                  isActive: _asBool(warehouseRow['is_active']),
                  onHand: onHand,
                  available: available,
                  reserved: reserved,
                  inbound: inbound,
                  outbound: outbound,
                  damaged: damaged,
                  safetyStock: safetyStock,
                  reorderPoint: reorderPoint,
                  reorderQty: reorderQty,
                  lastCountedAt: lastCountedAt,
                  bins: bins,
                );
              })
              .toList(growable: false)
            ..sort((a, b) {
              if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
              return b.available.compareTo(a.available);
            });

      return result;
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün depo stokları alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(
        AppStrings.t('Supabase ürün depo stokları alınamadı: $e'),
      );
    }
  }

  Future<StockCountSession> _fetchStockCountSessionFromSupabase() async {
    try {
      final client = Supabase.instance.client;

      final activeCountRows = List<Map<String, dynamic>>.from(
        await client
            .from('cycle_counts')
            .select()
            .inFilter('status', ['draft', 'counting'])
            .order('created_at', ascending: false)
            .limit(1),
      );

      if (activeCountRows.isNotEmpty) {
        final countRow = activeCountRows.first;
        final warehouseId = countRow['warehouse_id'].toString();
        final warehouseRow = await client
            .from('warehouses')
            .select()
            .eq('id', warehouseId)
            .single();

        final itemRows = List<Map<String, dynamic>>.from(
          await client
              .from('cycle_count_items')
              .select()
              .eq('cycle_count_id', countRow['id'])
              .order('line_no', ascending: true),
        );
        final balanceRows = List<Map<String, dynamic>>.from(
          await client
              .from('inventory_balances')
              .select('id, product_id, bin_id, sku, on_hand')
              .eq('warehouse_id', warehouseId),
        );

        final binIds = balanceRows
            .map((row) => row['bin_id']?.toString())
            .whereType<String>()
            .toSet()
            .toList(growable: false);
        final productIds = {
          ...itemRows.map((row) => row['product_id'].toString()),
          ...balanceRows.map((row) => row['product_id'].toString()),
        }.toList(growable: false);

        final binsById = await _fetchBinsById(binIds);
        final productsById = await _fetchProductsById(productIds);
        final balancesByProduct = <String, List<Map<String, dynamic>>>{};

        for (final row in balanceRows) {
          final productId = row['product_id'].toString();
          balancesByProduct.putIfAbsent(productId, () => []).add(row);
        }

        var lines = itemRows
            .map((row) {
              final productId = row['product_id'].toString();
              final matchingBalances =
                  balancesByProduct[productId] ??
                  const <Map<String, dynamic>>[];
              final matchingBalance = matchingBalances.isEmpty
                  ? null
                  : matchingBalances.first;
              final binId =
                  matchingBalance?['bin_id']?.toString() ??
                  countRow['bin_id']?.toString();
              final binRow = binId == null ? null : binsById[binId];

              return StockCountLine(
                id: row['id'].toString(),
                balanceId: matchingBalance?['id']?.toString(),
                productId: productId,
                sku: (row['sku'] ?? '').toString(),
                barcode: productsById[productId]?['barcode']?.toString(),
                productName:
                    (row['product_name'] ??
                            productsById[productId]?['name'] ??
                            '')
                        .toString(),
                warehouseId: warehouseId,
                warehouseName: (warehouseRow['name'] ?? '').toString(),
                binId: binId,
                location: (binRow?['code'] ?? '').toString(),
                expectedQty: _asInt(row['expected_qty']),
                countedQty: _asInt(row['counted_qty']),
                note: row['note']?.toString(),
              );
            })
            .toList(growable: false);

        if (lines.isEmpty && balanceRows.isNotEmpty) {
          final userId = _requireCurrentUserId();
          lines = await _buildStockCountLines(
            warehouseId: warehouseId,
            warehouseName: (warehouseRow['name'] ?? '').toString(),
            balanceRows: balanceRows,
          );
          await _upsertCycleCountItems(
            userId: userId,
            countId: countRow['id'].toString(),
            lines: lines,
          );
        }

        return StockCountSession(
          id: countRow['id'].toString(),
          countNo: (countRow['count_no'] ?? _generateCountNo()).toString(),
          warehouseId: warehouseId,
          warehouseName: (warehouseRow['name'] ?? '').toString(),
          binId: countRow['bin_id']?.toString(),
          binName: countRow['bin_id'] == null
              ? null
              : binsById[countRow['bin_id'].toString()]?['name']?.toString(),
          status: (countRow['status'] ?? 'counting').toString(),
          lines: lines,
        );
      }

      final warehouseRow = await _resolveDefaultWarehouseRow();
      if (warehouseRow == null) {
        return const StockCountSession(
          id: null,
          countNo: 'CC-LIVE',
          warehouseId: '',
          warehouseName: '',
          binId: null,
          binName: null,
          status: 'draft',
          lines: [],
        );
      }

      final warehouseId = warehouseRow['id'].toString();
      final balanceRows = List<Map<String, dynamic>>.from(
        await client
            .from('inventory_balances')
            .select('id, warehouse_id, bin_id, product_id, sku, on_hand')
            .eq('warehouse_id', warehouseId)
            .order('on_hand', ascending: false),
      );

      final lines = await _buildStockCountLines(
        warehouseId: warehouseId,
        warehouseName: (warehouseRow['name'] ?? '').toString(),
        balanceRows: balanceRows,
      );

      final userId = _requireCurrentUserId();
      final draftRow = await _createCycleCountRow(
        userId: userId,
        warehouseId: warehouseId,
        status: 'counting',
      );

      await _upsertCycleCountItems(
        userId: userId,
        countId: draftRow['id'].toString(),
        lines: lines,
      );

      return StockCountSession(
        id: draftRow['id'].toString(),
        countNo: (draftRow['count_no'] ?? _generateCountNo()).toString(),
        warehouseId: warehouseId,
        warehouseName: (warehouseRow['name'] ?? '').toString(),
        binId: null,
        binName: null,
        status: (draftRow['status'] ?? 'counting').toString(),
        lines: lines,
      );
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase stok sayım verisi alınamadı: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase stok sayım verisi alınamadı: $e'));
    }
  }

  Future<StockCountSession> _saveStockCountSessionInSupabase(
    StockCountSession session,
  ) async {
    try {
      final client = Supabase.instance.client;
      final userId = _requireCurrentUserId();
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final wasAlreadyReconciled = session.status == 'reconciled';

      final countRow = session.id == null
          ? await _createCycleCountRow(
              userId: userId,
              warehouseId: session.warehouseId,
              binId: session.binId,
              status: 'reconciled',
              countNo: session.countNo,
              countedAtIso: nowIso,
              reconciledAtIso: nowIso,
              countedBy: 'Mobil Operasyon',
            )
          : await client
                .from('cycle_counts')
                .update({
                  'status': 'reconciled',
                  'counted_at': nowIso,
                  'reconciled_at': nowIso,
                  'counted_by': 'Mobil Operasyon',
                })
                .eq('id', session.id!)
                .select()
                .single();

      final countId = countRow['id'].toString();
      await _upsertCycleCountItems(
        userId: userId,
        countId: countId,
        lines: session.lines,
      );

      if (wasAlreadyReconciled) {
        return session.copyWith(
          id: countId,
          countNo: (countRow['count_no'] ?? session.countNo).toString(),
          status: 'reconciled',
        );
      }

      final movementRows = <Map<String, dynamic>>[];
      for (final line in session.lines) {
        final targetBinId = line.binId ?? session.binId;
        if (targetBinId == null || targetBinId.isEmpty) {
          throw Exception(AppStrings.t('Sayım lokasyonu bulunamadı.'));
        }

        if (line.balanceId != null && line.balanceId!.isNotEmpty) {
          await client
              .from('inventory_balances')
              .update({'on_hand': line.countedQty, 'last_counted_at': nowIso})
              .eq('id', line.balanceId!);
        } else if (line.countedQty > 0) {
          await client.from('inventory_balances').insert({
            'user_id': userId,
            'warehouse_id': session.warehouseId,
            'bin_id': targetBinId,
            'product_id': line.productId,
            'sku': line.sku,
            'on_hand': line.countedQty,
            'last_counted_at': nowIso,
          });
        }

        if (!line.hasVariance) continue;

        movementRows.add({
          'user_id': userId,
          'product_id': line.productId,
          'warehouse_id': session.warehouseId,
          'bin_id': targetBinId,
          'type': 'cycle_count_adjustment',
          'quantity': line.variance,
          'source': 'Stok sayım ${countRow['count_no']}',
          'note': line.note ?? 'Cycle count reconciliation',
          'reference_type': 'cycle_count',
          'reference_id': countId,
          'balance_after': line.countedQty,
        });
      }

      if (movementRows.isNotEmpty) {
        await client.from('stock_movements').insert(movementRows);
      }

      return session.copyWith(
        id: countId,
        countNo: (countRow['count_no'] ?? session.countNo).toString(),
        status: 'reconciled',
      );
    } on PostgrestException catch (e) {
      throw Exception(
        AppStrings.t('Supabase stok sayımı kaydedilemedi: ${e.message}'),
      );
    } catch (e) {
      throw Exception(AppStrings.t('Supabase stok sayımı kaydedilemedi: $e'));
    }
  }

  Future<void> _upsertCycleCountItems({
    required String userId,
    required String countId,
    required List<StockCountLine> lines,
  }) async {
    if (lines.isEmpty) return;

    final itemPayloads = lines
        .asMap()
        .entries
        .map((entry) {
          final line = entry.value;
          return {
            'user_id': userId,
            'cycle_count_id': countId,
            'product_id': line.productId,
            'sku': line.sku,
            'product_name': line.productName,
            'expected_qty': line.expectedQty,
            'counted_qty': line.countedQty,
            'line_no': entry.key + 1,
            if (line.note != null && line.note!.isNotEmpty) 'note': line.note,
          };
        })
        .toList(growable: false);

    await Supabase.instance.client
        .from('cycle_count_items')
        .upsert(itemPayloads, onConflict: 'user_id,cycle_count_id,line_no');
  }

  Future<List<StockCountLine>> _buildStockCountLines({
    required String warehouseId,
    required String warehouseName,
    required List<Map<String, dynamic>> balanceRows,
  }) async {
    if (balanceRows.isEmpty) return const [];

    final binIds = balanceRows
        .map((row) => row['bin_id']?.toString())
        .whereType<String>()
        .toSet()
        .toList(growable: false);
    final productIds = balanceRows
        .map((row) => row['product_id'].toString())
        .toSet()
        .toList(growable: false);

    final binsById = await _fetchBinsById(binIds);
    final productsById = await _fetchProductsById(productIds);

    return balanceRows
        .asMap()
        .entries
        .map((entry) {
          final row = entry.value;
          final productId = row['product_id'].toString();
          final binId = row['bin_id']?.toString();
          final binRow = binId == null ? null : binsById[binId];
          final productRow = productsById[productId];

          return StockCountLine(
            id: row['id'].toString(),
            balanceId: row['id'].toString(),
            productId: productId,
            sku: (row['sku'] ?? '').toString(),
            barcode: productRow?['barcode']?.toString(),
            productName:
                (productRow?['name'] ?? row['sku'] ?? AppStrings.t('Ürün'))
                    .toString(),
            warehouseId: warehouseId,
            warehouseName: warehouseName,
            binId: binId,
            location: (binRow?['code'] ?? '').toString(),
            expectedQty: _asInt(row['on_hand']),
            countedQty: _asInt(row['on_hand']),
            note: null,
          );
        })
        .toList(growable: false);
  }

  Future<Map<String, dynamic>?> _resolveDefaultWarehouseRow() async {
    final client = Supabase.instance.client;
    final defaultRows = List<Map<String, dynamic>>.from(
      await client
          .from('warehouses')
          .select()
          .eq('is_active', true)
          .eq('is_default', true)
          .limit(1),
    );
    if (defaultRows.isNotEmpty) {
      return defaultRows.first;
    }

    final fallbackRows = List<Map<String, dynamic>>.from(
      await client
          .from('warehouses')
          .select()
          .eq('is_active', true)
          .order('priority', ascending: true)
          .limit(1),
    );
    if (fallbackRows.isNotEmpty) {
      return fallbackRows.first;
    }
    return null;
  }

  Future<Map<String, Map<String, dynamic>>> _fetchBinsById(
    List<String> binIds,
  ) async {
    if (binIds.isEmpty) return const {};

    final rows = List<Map<String, dynamic>>.from(
      await Supabase.instance.client
          .from('warehouse_bins')
          .select('id, code, name')
          .inFilter('id', binIds),
    );
    return {for (final row in rows) row['id'].toString(): row};
  }

  Future<Map<String, Map<String, dynamic>>> _fetchProductsById(
    List<String> productIds,
  ) async {
    if (productIds.isEmpty) return const {};

    final rows = List<Map<String, dynamic>>.from(
      await Supabase.instance.client
          .from('products')
          .select('id, name, barcode')
          .inFilter('id', productIds),
    );
    return {for (final row in rows) row['id'].toString(): row};
  }

  String _generateCountNo() {
    final now = DateTime.now();
    final month = now.month.toString().padLeft(2, '0');
    final day = now.day.toString().padLeft(2, '0');
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');
    return 'CC-${now.year}$month$day-$hh$mm$ss';
  }

  Future<Map<String, dynamic>> _createCycleCountRow({
    required String userId,
    required String warehouseId,
    required String status,
    String? binId,
    String? countNo,
    String? countedAtIso,
    String? reconciledAtIso,
    String? countedBy,
  }) async {
    final client = Supabase.instance.client;

    for (var attempt = 0; attempt < 4; attempt++) {
      final candidateCountNo =
          attempt == 0 && countNo != null && countNo.isNotEmpty
          ? countNo
          : _generateCountNo();
      try {
        return await client
            .from('cycle_counts')
            .insert({
              'user_id': userId,
              'count_no': candidateCountNo,
              'warehouse_id': warehouseId,
              if (binId != null && binId.isNotEmpty) 'bin_id': binId,
              'status': status,
              if (countedAtIso != null) 'counted_at': countedAtIso,
              if (reconciledAtIso != null) 'reconciled_at': reconciledAtIso,
              if (countedBy != null && countedBy.isNotEmpty)
                'counted_by': countedBy,
            })
            .select()
            .single();
      } on PostgrestException catch (e) {
        if (!_isCycleCountNoConflict(e) || attempt == 3) {
          rethrow;
        }
        await Future<void>.delayed(const Duration(milliseconds: 1100));
      }
    }

    throw Exception(AppStrings.t('Yeni stok sayımı oluşturulamadı.'));
  }

  bool _isCycleCountNoConflict(PostgrestException error) {
    final details = [
      error.code ?? '',
      error.message,
      error.details ?? '',
      error.hint ?? '',
    ].join(' ');

    return details.contains('23505') ||
        details.contains('cycle_counts_user_id_count_no_key');
  }

  String _requireCurrentUserId() {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null || userId.isEmpty) {
      throw Exception(AppStrings.t('Supabase kullanıcı oturumu bulunamadı.'));
    }
    return userId;
  }

  Future<String?> _resolveDefaultWarehouseId() async {
    final row = await _resolveDefaultWarehouseRow();
    return row?['id']?.toString();
  }

  Future<(String, String)> _resolveDefaultWarehouseBin(
    String? defaultWarehouseId,
  ) async {
    final client = Supabase.instance.client;
    final warehouseId = defaultWarehouseId;

    if (warehouseId == null) {
      throw Exception(AppStrings.t('Aktif depo bulunamadı.'));
    }

    final binRows = List<Map<String, dynamic>>.from(
      await client
          .from('warehouse_bins')
          .select('id')
          .eq('warehouse_id', warehouseId)
          .eq('is_active', true)
          .order('is_pickable', ascending: false)
          .order('picking_priority', ascending: true)
          .limit(1),
    );

    if (binRows.isEmpty) {
      throw Exception(
        AppStrings.t('Varsayılan depo için lokasyon bulunamadı.'),
      );
    }

    return (warehouseId, binRows.first['id'].toString());
  }

  WarehouseOverview _overviewFromCreatedWarehouse({
    required Map<String, dynamic> warehouseRow,
    required Map<String, dynamic> binRow,
  }) {
    return WarehouseOverview(
      id: warehouseRow['id'].toString(),
      code: (warehouseRow['code'] ?? '').toString(),
      name: (warehouseRow['name'] ?? '').toString(),
      warehouseType: (warehouseRow['warehouse_type'] ?? '').toString(),
      city: (warehouseRow['city'] ?? '').toString(),
      country: (warehouseRow['country'] ?? '').toString(),
      address: (warehouseRow['address'] ?? '').toString(),
      isActive: _asBool(warehouseRow['is_active']),
      isDefault: _asBool(warehouseRow['is_default']),
      priority: _asInt(warehouseRow['priority']),
      binCount: 1,
      productCount: 0,
      lowStockCount: 0,
      transferInFlightCount: 0,
      openPurchaseCount: 0,
      onHand: 0,
      available: 0,
      reserved: 0,
      inbound: 0,
      outbound: 0,
      damaged: 0,
      bins: [
        WarehouseBinOverview(
          id: binRow['id'].toString(),
          code: (binRow['code'] ?? '').toString(),
          name: (binRow['name'] ?? '').toString(),
          zone: (binRow['zone'] ?? '').toString(),
          isPickable: _asBool(binRow['is_pickable']),
        ),
      ],
    );
  }

  String _normalizeWarehouseCode(String value) {
    final cleaned = value.trim().toUpperCase();
    return cleaned.replaceAll(RegExp(r'\s+'), '-');
  }

  String _primaryBinCodeFor(String warehouseCode) => '$warehouseCode-MAIN-01';

  Map<String, dynamic>? _preferredBalanceRow(
    List<Map<String, dynamic>> rows,
    String? defaultWarehouseId,
  ) {
    if (rows.isEmpty) return null;

    final sorted = [...rows]
      ..sort((a, b) {
        final aDefault = a['warehouse_id'] == defaultWarehouseId ? 1 : 0;
        final bDefault = b['warehouse_id'] == defaultWarehouseId ? 1 : 0;
        if (aDefault != bDefault) return bDefault.compareTo(aDefault);
        return _asInt(b['on_hand']).compareTo(_asInt(a['on_hand']));
      });
    return sorted.first;
  }

  PickingStatus _statusFromDb(String value) {
    switch (value.toLowerCase()) {
      case 'in_progress':
      case 'inprogress':
        return PickingStatus.inProgress;
      case 'completed':
        return PickingStatus.completed;
      case 'pending':
      default:
        return PickingStatus.pending;
    }
  }

  PickingPriority _priorityFromDb(String value) {
    switch (value.toLowerCase()) {
      case 'high':
        return PickingPriority.high;
      case 'urgent':
        return PickingPriority.urgent;
      case 'normal':
      default:
        return PickingPriority.normal;
    }
  }

  StockMovementType _movementTypeFromDb(String value) {
    switch (value.toLowerCase()) {
      case 'inbound':
        return StockMovementType.inbound;
      case 'sale':
        return StockMovementType.sale;
      case 'return_inbound':
      case 'returninbound':
        return StockMovementType.returnInbound;
      case 'adjustment':
      default:
        return StockMovementType.adjustment;
    }
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse('${value ?? 0}') ?? 0;
  }

  bool _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    final normalized = (value ?? '').toString().trim().toLowerCase();
    return normalized == 'true' || normalized == '1';
  }

  DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString());
  }

  // İleride: picking tamamla, stok sayım gönderme vb. methodlar buraya gelecek.
}
