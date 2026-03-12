# Release Showcase Playbook

Bu paket, projeyi LinkedIn demosu icin temiz ve anlamli bir veri setiyle toparlamak icin hazirlandi.

## 1. SQL migration sirasi

Supabase SQL Editor'da su dosyalari sirasiyla calistir:

1. `supabase/migrations/20260312_team_roles.sql`
2. `supabase/migrations/20260312_auth_signup_guard.sql`
3. `supabase/migrations/20260312_team_shared_reads.sql`
4. `supabase/migrations/20260312_team_membership_repair.sql`
5. `supabase/migrations/20260312_team_context_backfill.sql`
6. `supabase/migrations/20260312_release_polish_shared_reads.sql`

## 2. Eski test hesaplarini temizle

Calistir:

- `supabase/release_account_cleanup.sql`

Gerekirse dosya icindeki e-posta listesini kendi eski test hesaplarina gore guncelle.

## 3. Kurucu hesabi netlestir

Kurucu hesap mantigi:

- Once kurucu hesap olusturulur.
- Sonra ekip davetleri acilir.
- Davetli hesaplar uygulama icinden kayit olur ve rol claim eder.

Kurucu hesap icin:

1. Uygulamada gercek kurucu e-posta ile kayit ol.
2. E-posta dogrulamasini tamamla.
3. Asagidaki dosyada `replace-with-founder-email@example.com` alanini kurucu e-postanla degistir:
   `supabase/release_showcase_accounts.sql`
4. Dosyayi SQL Editor'da calistir.

Hazir showcase davetleri:

- `finance.admin@atlasfulfillment.com` -> `admin`
- `ops.manager@atlasfulfillment.com` -> `manager`
- `warehouse.operator@atlasfulfillment.com` -> `operator`
- `audit.viewer@atlasfulfillment.com` -> `viewer`

Bu hesaplar uygulama icinden kayit olup daveti otomatik claim eder.

## 4. Showcase veri setini yukle

Asagidaki dosyada ayni kurucu e-postasini guncelle:

- `supabase/seed_showcase.sql`

Sonra dosyayi SQL Editor'da calistir.

Bu set su ekranlari doldurur:

- Siparisler
- Urunler
- Depolar
- Kargo
- Fatura merkezi
- Toplama
- Stok sayimi

## 5. Uygulama dogrulama akisi

1. Uygulamayi tam kapat.
2. Tekrar `flutter run --dart-define-from-file=env/supabase.local.json` ile baslat.
3. Kurucu hesapla giris yap.
4. Firma ayarlarinda vergi ve e-fatura alanlarini kontrol et.
5. Siparisler / Depo / Kargo / Fatura ekranlarini kontrol et.
6. Davetli hesaplari tek tek kayit edip rol bazli gorunumleri kontrol et.

## 6. Son kontrol listesi

- Kurucu `owner` gorunuyor mu
- Ekip ekraninda 4 anlamli rol hazir mi
- Operator siparis/depo/kargo verisini goruyor mu
- Viewer salt okunur veri goruyor mu
- Admin fatura merkezini gorebiliyor mu
- Fatura detayindan PDF onizleme aciliyor mu
- Depo genel bakisinda stok ve lokasyonlar dolu mu
- Stok sayim ekraninda taslak oturum geliyor mu
