# Çoklu Depo Veri Modeli

Bu doküman `marketplace_ops` için eklenen çoklu depo çekirdeğini açıklar.

## Amaç

Tek toplam stok mantığından çıkıp aşağıdaki akışları desteklemek:

- birden fazla şehir / depo
- depo içi raf / bin yönetimi
- depo bazlı stok bakiyesi
- sipariş için stok rezervasyonu
- depolar arası transfer
- tedarikçi ve satın alma siparişi
- yeniden sipariş kuralları
- sayım / mutabakat

## Yeni tablolar

- `public.warehouses`
  Depo master kaydı. Şehir, tip, öncelik ve varsayılan depo bilgisi burada tutulur.

- `public.warehouse_bins`
  Depo içindeki fiziksel lokasyonlar. Raf, pick-face, bulk, iade alanı gibi alt bölgeleri temsil eder.

- `public.inventory_balances`
  Ürün stok bakiyesi. En kritik tablo budur.
  Bir ürünün belirli `warehouse + bin` içindeki:
  - `on_hand`
  - `reserved`
  - `inbound`
  - `outbound`
  - `damaged`
  miktarlarını tutar.

- `public.stock_reservations`
  Sipariş bazlı stok tahsisi. Sipariş hangi depodan karşılanacaksa burada izlenir.

- `public.transfer_orders`
  Depolar arası transfer başlığı.

- `public.transfer_items`
  Transfer içindeki ürün satırları.

- `public.suppliers`
  Tedarikçi master verisi.

- `public.purchase_orders`
  Satın alma siparişi başlığı.

- `public.purchase_order_items`
  Satın alma ürün satırları.

- `public.inventory_reorder_rules`
  Ürün + depo bazlı min/max ve reorder kuralı.

- `public.cycle_counts`
  Sayım başlığı.

- `public.cycle_count_items`
  Sayım satırları.

## Genişletilen mevcut tablolar

- `public.products`
  Yeni alanlar:
  - `barcode`
  - `brand`
  - `unit`
  - `track_lot`
  - `track_serial`

- `public.orders`
  - `fulfillment_warehouse_id`

- `public.shipments`
  - `warehouse_id`

- `public.picking_tasks`
  - `warehouse_id`

- `public.picking_items`
  - `bin_id`

- `public.stock_movements`
  Yeni alanlar:
  - `warehouse_id`
  - `bin_id`
  - `reference_type`
  - `reference_id`
  - `unit_cost`
  - `balance_after`

  Yeni hareket tipleri:
  - `transfer_in`
  - `transfer_out`
  - `purchase_receipt`
  - `damage`
  - `cycle_count_adjustment`
  - `reservation`
  - `reservation_release`

## Kritik tasarım kararı

`products.total_stock` alanı korunmuştur.
Sebep: mevcut uygulama ekranları bunu kullanıyor.

Yeni trigger:
- `trg_inventory_balances_refresh_product_stock`

Bu trigger `inventory_balances` değiştiğinde ilgili ürünün `total_stock` alanını otomatik toplar.
Yani yeni çoklu depo modeli ile eski ürün ekranları aynı anda yaşayabilir.

## Önerilen uygulama akışı

1. Depolar
   Önce `warehouses` ve `warehouse_bins` yönetim ekranı açılır.

2. Stok
   Ürün detayında toplam stok yerine depo kırılımı gösterilir.

3. Sipariş tahsisi
   Sipariş oluştuğunda `stock_reservations` kaydı açılır.

4. Picking
   `picking_tasks` ve `picking_items` artık depo + bin odaklı çalışır.

5. Transfer
   Bölgesel stok dengeleme için `transfer_orders` kullanılır.

6. Tedarik
   Reorder kuralları düşük stokta `purchase_orders` oluşturur.

7. Sayım
   `cycle_counts` ile fark bulunur, `stock_movements` içine düzeltme düşülür.

## Bu modelle gelen fayda

- hangi depoda kaç stok var sorusu netleşir
- hangi raf / bin içinde olduğu izlenir
- rezervli stok ile serbest stok ayrılır
- oversell riski azalır
- şehirler arası transfer görünür olur
- tedarik planı veriyle çalışır
- depo operasyonu denetlenebilir hale gelir
