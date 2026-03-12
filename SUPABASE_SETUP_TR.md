# Supabase Kurulum Rehberi (Bu Proje İçin)

Bu proje için Supabase entegrasyonu **auth + tüm aktif modüller** için bağlandı.

## 1) Supabase Projesi Aç
1. [Supabase Dashboard](https://supabase.com/dashboard) üzerinden yeni proje oluştur.
2. Bölge seçimi yap (Türkiye için genelde EU region daha düşük gecikme verir).
3. Proje açılınca:
   - `Project Settings -> API -> Project URL`
   - `Project Settings -> API -> anon public key`
   değerlerini al.

## 2) Authentication Ayarı
1. `Authentication -> Providers -> Email` aktif olsun.
2. İlk kullanıcıyı aç:
   - Dashboard üzerinden manuel kullanıcı ekleyebilirsin
   - veya uygulamadan sign-up ekranı ekleyip sonradan açabiliriz.

## 3) Flutter Çalıştırma (Önemli)
Paylaşım güvenliği için repo varsayılan olarak Supabase kapalı gelir. URL ve anahtarları yerel `dart-define` dosyasından vermen gerekir.

Yeni başlayan için en temiz yol: `dart-define-from-file` kullanmak.

1. Örnek dosyayı kopyala:

```bash
cp env/supabase.local.example.json env/supabase.local.json
```

2. `env/supabase.local.json` içinde `SUPABASE_URL` ve `SUPABASE_ANON_KEY` değerlerini gir.
3. `USE_SUPABASE_AUTH` alanını `true` yap.

4. Uygulamayı çalıştır:

```bash
flutter run --dart-define-from-file=env/supabase.local.json
```

Alternatif olarak tek satır `dart-define` ile de çalıştırabilirsin:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=USE_SUPABASE_AUTH=true
```

Farklı bir Supabase projesine geçeceksen URL'i override etmeye devam edebilirsin:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://YOUR_PROJECT_REF.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=YOUR_ANON_KEY \
  --dart-define=USE_SUPABASE_AUTH=true
```

## 4) Bu Aşamada Ne Aktif?
- Login ekranı Supabase `signInWithPassword` ile giriş yapar.
- Oturum saklanır, uygulama açılışında session geri yüklenir.
- Logout Supabase `signOut` ile kapatılır.

## 5) Mevcut Durum
- Login / session yönetimi Supabase Auth üzerinden çalışır.
- `orders`, `products`, `shipping`, `channels`, `settings`, `billing`, `warehouse`, `analytics` modülleri Supabase verisi ile çalışır.
- Mock/özel API fallback yalnızca Supabase kapalı senaryolar için bırakılmıştır.

## 6) Geçiş Durumu (Tamamlananlar)
1. `profiles` tablosu + RLS ✅
2. `orders` tablosu + `orders_repository` ✅
3. `products` tablosu + `products_repository` ✅
4. `shipping` modülü ✅
5. `channels` modülü ✅
6. `settings` modülü ✅
7. `billing` modülü (`invoices`) ✅
8. `warehouse` modülü (`picking_tasks`, `picking_items`, `stock_movements`) ✅
9. `analytics` modülü (Supabase aggregate sorguları) ✅

## 7) Orders Modülü (Yeni)
`lib/features/orders/infrastructure/orders_repository.dart` artık Supabase auth açıkken veriyi `public.orders` tablosundan okur/yazar:

- Sipariş listesi: Supabase `orders` tablosundan çekilir
- Sipariş detay: Supabase `orders` tablosundan çekilir
- Durum güncelleme: Supabase üzerinde `status` alanı güncellenir
- İstatistik: Supabase’ten gelen liste üzerinden hesaplanır

`supabase/schema.sql` dosyasında `orders` tablosu ve RLS policy’leri eklendi.

Uygulamada sipariş görünmüyorsa tablo boş olabilir. Hızlı test için SQL Editor’da örnek kayıt ekleyebilirsin:

```sql
insert into public.orders (user_id, external_order_no, channel, customer_name, total_amount, status, items)
values
(
  (select id from auth.users order by created_at asc limit 1),
  'MP-2001',
  'Trendyol',
  'Test Müşteri',
  499.90,
  'new',
  '[{"id":1,"sku":"SKU-001","name":"Demo Ürün 1","quantity":2,"price":199.95}]'::jsonb
),
(
  (select id from auth.users order by created_at asc limit 1),
  'MP-2002',
  'Amazon',
  'Test Müşteri 2',
  1299.00,
  'shipped',
  '[{"id":1,"sku":"SKU-002","name":"Demo Ürün 2","quantity":1,"price":1299}]'::jsonb
);
```

Alternatif: tek seferde demo veri için `supabase/seed_demo.sql` çalıştır.

## 8) Products Modülü (Yeni)
`lib/features/products/infrastructure/products_repository.dart` artık Supabase auth açıkken veriyi `public.products` tablosundan okur/yazar:

- Ürün listesi: Supabase `products` tablosundan çekilir
- Ürün ekleme: Supabase `products` tablosuna insert yapılır

`supabase/schema.sql` dosyasında `products` tablosu ve RLS policy’leri eklendi.

Hızlı test için örnek ürün:

```sql
insert into public.products (user_id, sku, name, category, total_stock, base_price, channel_stocks)
values
(
  (select id from auth.users order by created_at asc limit 1),
  'SKU-9001',
  'Demo Ürün A',
  'Elektronik',
  25,
  799.90,
  '[{"channelName":"Trendyol","isActive":true,"stock":10,"price":809.90},{"channelName":"Amazon","isActive":true,"stock":15,"price":799.90}]'::jsonb
);
```

Alternatif: tek seferde demo veri için `supabase/seed_demo.sql` çalıştır.

## 9) Shipping Modülü (Yeni)
`lib/features/shipping/infrastructure/shipping_repository.dart` artık Supabase auth açıkken veriyi `public.shipments` tablosundan okur/yazar:

- Kargo listesi: Supabase `shipments` tablosundan çekilir
- Takip no güncelleme: Supabase `shipments` üzerinde update yapılır
- Durum güncelleme: Supabase `shipments` üzerinde update yapılır
- Etiket URL: Supabase `label_url` alanından okunur
- İstatistik: Supabase’ten gelen liste üzerinden hesaplanır

`supabase/schema.sql` dosyasında `shipments` tablosu ve RLS policy’leri eklendi.
`supabase/seed_demo.sql` artık shipments için de örnek kayıt üretir.

## 10) Channels Modülü (Yeni)
`lib/features/channels/infrastructure/channels_repository.dart` artık Supabase auth açıkken veriyi `public.channels` tablosundan okur/yazar:

- Kanal listesi: Supabase `channels` tablosundan çekilir
- Bağlantı testi: Supabase üzerinde kanal durumu `connected` ve `last_sync_at` güncellenir
- Kanal ekle/düzenle/sil: Supabase `channels` tablosunda CRUD işlemleri yapılır

`supabase/schema.sql` dosyasında `channels` tablosu ve RLS policy’leri eklendi.
`supabase/seed_demo.sql` artık channels için de örnek kayıt üretir.

## 11) Settings Modülü (Yeni)
`lib/features/settings/infrastructure/settings_repository.dart` artık Supabase auth açıkken şirket ve bildirim ayarlarını kalıcı olarak `public.company_settings` ve `public.notification_settings` tablolarından okur/yazar:

- Firma ayarları: Supabase `company_settings` tablosundan okunur/yazılır
- Bildirim tercihleri: Supabase `notification_settings` tablosundan okunur/yazılır
- Ayarlar menüsündeki “Bildirim Tercihleri” kartı artık gerçek ekrana yönlenir

`supabase/schema.sql` dosyasında `company_settings` ve `notification_settings` tabloları + RLS policy’leri eklendi.
`supabase/seed_demo.sql` artık settings için de örnek kayıt üretir.

## 12) Billing Modülü (Yeni)
`lib/features/billing/infrastructure/billing_repository.dart` Supabase auth açıkken veriyi `public.invoices` tablosundan okur.

- Fatura listesi: `invoices` tablosundan çekilir
- Bekleyen filtre: `status = pending` ile çalışır

`supabase/schema.sql` dosyasında `invoices` tablosu + RLS policy’leri eklendi.

## 13) Warehouse Modülü (Yeni)
`lib/features/warehouse/infrastructure/warehouse_repository.dart` Supabase auth açıkken:

- Toplama kuyruğunu `public.picking_tasks` ve `public.picking_items` tablolarından çeker
- Stok hareketlerini `public.stock_movements` tablosundan çeker

`supabase/schema.sql` dosyasında bu tablolar ve RLS policy’leri eklendi.

## 14) Analytics Modülü (Yeni)
`lib/features/analytics/infrastructure/analytics_repository.dart` Supabase auth açıkken:

- KPI hesaplarını `orders` ve `channels` verileri üzerinden üretir
- Kritik uyarıları `products` (düşük stok) + `channels` (bağlantı sorunları) + iade oranı verilerinden üretir

Ek tablo gerekmeden mevcut Supabase tabloları üzerinden çalışır.

## 15) Hızlı Kontrol Listesi
- [ ] Proje URL'i `https://YOUR_PROJECT_REF.supabase.co` (veya override edildi)
- [ ] `SUPABASE_ANON_KEY` doğru
- [ ] Email provider aktif
- [ ] Giriş yapacak kullanıcı mevcut
- [ ] Uygulama `dart-define` ile başlatıldı
- [ ] `supabase/schema.sql` SQL'i çalıştırıldı
- [ ] `orders` tablosunda test verisi var
- [ ] `products` tablosunda test verisi var
- [ ] `shipments` tablosunda test verisi var
- [ ] `channels` tablosunda test verisi var
- [ ] `company_settings` tablosunda test verisi var
- [ ] `notification_settings` tablosunda test verisi var
- [ ] `invoices` tablosunda test verisi var
- [ ] `picking_tasks` tablosunda test verisi var
- [ ] `picking_items` tablosunda test verisi var
- [ ] `stock_movements` tablosunda test verisi var
