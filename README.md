# marketplace_ops

Marketplace operasyonlarını yönetmek için Flutter tabanlı mobil panel.

## Supabase Kurulumu
- Proje içinde Türkçe adım adım rehber: [SUPABASE_SETUP_TR.md](SUPABASE_SETUP_TR.md)
- Çoklu depo veri modeli: [MULTI_WAREHOUSE_TR.md](MULTI_WAREHOUSE_TR.md)
- Başlangıç SQL şeması: [supabase/schema.sql](supabase/schema.sql)
- Demo seed: [supabase/seed_demo.sql](supabase/seed_demo.sql)
- Not: `orders`, `products`, `shipping`, `channels`, `settings`, `billing`, `warehouse` ve `analytics` modülleri Supabase verisi ile çalışır. Gerekli tablolar: `public.orders`, `public.products`, `public.shipments`, `public.channels`, `public.company_settings`, `public.notification_settings`, `public.invoices`, `public.picking_tasks`, `public.picking_items`, `public.stock_movements`.
- Çoklu depo çekirdeği için ek tablolar: `public.warehouses`, `public.warehouse_bins`, `public.inventory_balances`, `public.stock_reservations`, `public.transfer_orders`, `public.transfer_items`, `public.suppliers`, `public.purchase_orders`, `public.purchase_order_items`, `public.inventory_reorder_rules`, `public.cycle_counts`, `public.cycle_count_items`.
- `channels` ekranında kanal ekle/düzenle/sil işlemleri Supabase CRUD olarak çalışır.
- `settings` ekranında firma ayarları ve bildirim tercihleri Supabase üzerinde kalıcı kaydedilir.

## Çalıştırma
Repo artık varsayılan olarak gizlilik odaklı mock/demo modunda açılır. Bu modda Supabase veya canlı üretim API bağlantısı kurulmaz.

```bash
flutter run
```

Gerçek servisleri yeniden açmak istersen:

```bash
cp env/supabase.local.example.json env/supabase.local.json
flutter run --dart-define-from-file=env/supabase.local.json
```

`env/supabase.local.json` dosyası lokal kullanım içindir ve `.gitignore` ile korunur. Örnek şablon: `env/supabase.local.example.json`

Güvenlik notu: Supabase kullanacaksan `SUPABASE_URL`, `SUPABASE_ANON_KEY` ve gerekirse `PROD_API_BASE_URL` değerlerini yalnızca yerel dosyada doldur. Repo içinde gerçek anahtar veya canlı proje referansı tutulmaz.
