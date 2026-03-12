import 'dart:ui';

class AppStrings {
  AppStrings._();

  static const supportedLocales = [Locale('tr'), Locale('en')];

  static String _languageCode = 'tr';

  static void setLanguage(String? code) {
    _languageCode = _normalizeLanguageCode(code);
  }

  static String get languageCode => _languageCode;
  static bool get isEnglish => _languageCode == 'en';
  static bool get isTurkish => _languageCode == 'tr';
  static Locale get locale => Locale(_languageCode);
  static String get dateLocale => isEnglish ? 'en_US' : 'tr_TR';

  static String normalizeLanguageCode(String? code) =>
      _normalizeLanguageCode(code);

  static String languageLabel(String code) {
    switch (_normalizeLanguageCode(code)) {
      case 'en':
        return 'English';
      case 'tr':
      default:
        return 'Türkçe';
    }
  }

  static String t(String input) {
    if (input.isEmpty) {
      return input;
    }

    final normalized = _normalizeKey(input);

    if (!isEnglish) {
      final normalizedTurkish = _normalizedTrMap[normalized];
      if (normalizedTurkish != null) {
        return normalizedTurkish;
      }

      for (final rule in _trRegexRules) {
        final match = rule.pattern.firstMatch(input);
        if (match != null) {
          return rule.resolve(match);
        }
      }

      return input;
    }

    final direct = _enMap[input];
    if (direct != null) {
      return direct;
    }

    final normalizedHit = _normalizedEnMap[normalized];
    if (normalizedHit != null) {
      return normalizedHit;
    }

    for (final rule in _regexRules) {
      final match = rule.pattern.firstMatch(input);
      if (match != null) {
        return rule.resolve(match);
      }
    }

    return input;
  }

  static String _normalizeLanguageCode(String? code) {
    final value = (code ?? '').trim().toLowerCase();
    if (value == 'en') {
      return 'en';
    }
    return 'tr';
  }

  static String _normalizeKey(String value) {
    return value
        .trim()
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  static final _normalizedEnMap = {
    for (final entry in _enMap.entries) _normalizeKey(entry.key): entry.value,
  };
  static final _normalizedTrMap = {
    for (final key in _enMap.keys) _normalizeKey(key): key,
  };

  static final List<_TranslationRule> _trRegexRules = [
    _TranslationRule(
      RegExp(r'^(\d+) dk once$'),
      (m) => '${m.group(1)} dk önce',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) sa once$'),
      (m) => '${m.group(1)} sa önce',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) saat once$'),
      (m) => '${m.group(1)} saat önce',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) gun once$'),
      (m) => '${m.group(1)} gün önce',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) siparis bugun goruldu$'),
      (m) => '${m.group(1)} sipariş bugün görüldü',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) stok sinyali acik$'),
      (m) => '${m.group(1)} stok sinyali açık',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) acik gorev$'),
      (m) => '${m.group(1)} açık görev',
    ),
    _TranslationRule(RegExp(r'^(\d+) depo$'), (m) => '${m.group(1)} depo'),
    _TranslationRule(RegExp(r'^(\d+) aktif$'), (m) => '${m.group(1)} aktif'),
    _TranslationRule(
      RegExp(r'^(\d+) lokasyon$'),
      (m) => '${m.group(1)} lokasyon',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) depo görünür$'),
      (m) => '${m.group(1)} depo görünür',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) adet satildi(?: · (.+))?$'),
      (m) => m.group(2) == null
          ? '${m.group(1)} adet satıldı'
          : '${m.group(1)} adet satıldı · ${m.group(2)}',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) tercih acik$'),
      (m) => '${m.group(1)} tercih açık',
    ),
    _TranslationRule(
      RegExp(r'^PDF paylasilamadi: (.+)$'),
      (m) => 'PDF paylaşılamadı: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Durum guncellenemedi: (.+)$'),
      (m) => 'Durum güncellenemedi: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Siparis durumu guncellenemedi: (.+)$'),
      (m) => 'Sipariş durumu güncellenemedi: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Etiket baglantisi hazir: (.+)$'),
      (m) => 'Etiket bağlantısı hazır: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^(.+) kopyalandi$'),
      (m) => '${m.group(1)} kopyalandı',
    ),
    _TranslationRule(
      RegExp(r'^Supabase depo ozeti alinamadi: (.+)$'),
      (m) => 'Supabase depo özeti alınamadı: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase urun depo stoklari alinamadi: (.+)$'),
      (m) => 'Supabase ürün depo stokları alınamadı: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase yapilandirilmis stok guncellenemedi: (.+)$'),
      (m) => 'Supabase yapılandırılmış stok güncellenemedi: ${m.group(1)}',
    ),
    _TranslationRule(RegExp(r'^Esik: (\d+)$'), (m) => 'Eşik: ${m.group(1)}'),
  ];

  static final List<_TranslationRule> _regexRules = [
    _TranslationRule(
      RegExp(r'^(\d+) dk once$'),
      (m) => '${m.group(1)} min ago',
    ),
    _TranslationRule(RegExp(r'^(\d+) sa once$'), (m) => '${m.group(1)} h ago'),
    _TranslationRule(
      RegExp(r'^(\d+) saat once$'),
      (m) => '${m.group(1)} h ago',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) gun once$'),
      (m) => '${m.group(1)} days ago',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) gün önce$'),
      (m) => '${m.group(1)} days ago',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) sa önce hareket$'),
      (m) => 'Movement ${m.group(1)} h ago',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) gün önce hareket$'),
      (m) => 'Movement ${m.group(1)} days ago',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) siparis bugun goruldu$'),
      (m) => '${m.group(1)} orders seen today',
    ),
    _TranslationRule(RegExp(r'^(\d+) adet$'), (m) => '${m.group(1)} pcs'),
    _TranslationRule(
      RegExp(r'^(\d+) kalem · (\d+) adet$'),
      (m) => '${m.group(1)} lines · ${m.group(2)} pcs',
    ),
    _TranslationRule(
      RegExp(r'^Toplanan: (\d+) / (\d+) adet$'),
      (m) => 'Picked: ${m.group(1)} / ${m.group(2)} pcs',
    ),
    _TranslationRule(RegExp(r'^Stok: (\d+)$'), (m) => 'Stock: ${m.group(1)}'),
    _TranslationRule(RegExp(r'^(\d+) sipariş$'), (m) => '${m.group(1)} orders'),
    _TranslationRule(
      RegExp(r'^(\d+) katalog kaydı$'),
      (m) => '${m.group(1)} catalog entries',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) / (\d+) kayıt$'),
      (m) => '${m.group(1)} / ${m.group(2)} records',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) sipariş görünür durumda$'),
      (m) => '${m.group(1)} orders are visible',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) stok sinyali acik$'),
      (m) => '${m.group(1)} stock alerts active',
    ),
    _TranslationRule(
      RegExp(r'^(\d+)/(\d+) kanal aktif$'),
      (m) => '${m.group(1)}/${m.group(2)} channels active',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) acik gorev$'),
      (m) => '${m.group(1)} open tasks',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) depo$'),
      (m) => '${m.group(1)} warehouses',
    ),
    _TranslationRule(RegExp(r'^(\d+) aktif$'), (m) => '${m.group(1)} active'),
    _TranslationRule(
      RegExp(r'^(\d+) lokasyon$'),
      (m) => '${m.group(1)} locations',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) depo görünür$'),
      (m) => '${m.group(1)} warehouses visible',
    ),
    _TranslationRule(RegExp(r'^(\d+) kanal$'), (m) => '${m.group(1)} channels'),
    _TranslationRule(RegExp(r'^(\d+) kayıt$'), (m) => '${m.group(1)} records'),
    _TranslationRule(RegExp(r'^(\d+) ürün$'), (m) => '${m.group(1)} items'),
    _TranslationRule(
      RegExp(r'^(\d+) bağlı$'),
      (m) => '${m.group(1)} connected',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) senkron$'),
      (m) => '${m.group(1)} syncing',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) gecikmiş$'),
      (m) => '${m.group(1)} delayed',
    ),
    _TranslationRule(RegExp(r'^(\d+) açık$'), (m) => '${m.group(1)} enabled'),
    _TranslationRule(
      RegExp(r'^(\d+) yeniden gönderim$'),
      (m) => '${m.group(1)} reshipments',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) askıda vaka ile birlikte izle$'),
      (m) => 'track with ${m.group(1)} on-hold cases',
    ),
    _TranslationRule(
      RegExp(r'^Eşik: (\d+)$'),
      (m) => 'Threshold: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Son sayım (.+)$'),
      (m) => 'Last count ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase depo özeti alınamadı: (.+)$'),
      (m) => 'Supabase warehouse overview could not be loaded: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase ürün depo stokları alınamadı: (.+)$'),
      (m) =>
          'Supabase product warehouse stocks could not be loaded: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase yapılandırılmış stok güncellenemedi: (.+)$'),
      (m) => 'Supabase structured stock could not be updated: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) kargolanacak$'),
      (m) => '${m.group(1)} to ship',
    ),
    _TranslationRule(
      RegExp(r'^Güvenlik skoru (\d+)/5$'),
      (m) => 'Security score ${m.group(1)}/5',
    ),
    _TranslationRule(
      RegExp(r'^Teslim: (\d+) · İade: (\d+) · İptal: (\d+)$'),
      (m) =>
          'Delivered: ${m.group(1)} · Returned: ${m.group(2)} · Cancelled: ${m.group(3)}',
    ),
    _TranslationRule(
      RegExp(r'^Değişim: ([+-]?\d+) adet, yeni stok: (\d+)$'),
      (m) => 'Change: ${m.group(1)} pcs, new stock: ${m.group(2)}',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) adet satildi(?: · (.+))?$'),
      (m) => m.group(2) == null
          ? '${m.group(1)} units sold'
          : '${m.group(1)} units sold · ${m.group(2)}',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) tercih acik$'),
      (m) => '${m.group(1)} preferences enabled',
    ),
    _TranslationRule(
      RegExp(r'^(\d+) tercih açık$'),
      (m) => '${m.group(1)} preferences enabled',
    ),
    _TranslationRule(
      RegExp(r'^Giriş yapılamadı: (.+)$'),
      (m) => 'Sign-in failed: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase giriş hatası: (.+)$'),
      (m) => 'Supabase sign-in error: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase firma ayarları kaydedilemedi: (.+)$'),
      (m) => 'Supabase company settings could not be saved: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase bildirim ayarları kaydedilemedi: (.+)$'),
      (m) => 'Supabase notification settings could not be saved: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase etiket oluşturulamadı: (.+)$'),
      (m) => 'Supabase label could not be created: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase kargo sevki yapılamadı: (.+)$'),
      (m) => 'Supabase shipment dispatch failed: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Supabase stok hareketi kaydedilemedi: (.+)$'),
      (m) => 'Supabase stock movement could not be recorded: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^PDF kaydedildi: (.+)$'),
      (m) => 'PDF saved: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^PDF paylasilamadi: (.+)$'),
      (m) => 'PDF could not be shared: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Durum guncellenemedi: (.+)$'),
      (m) => 'Status could not be updated: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Siparis durumu guncellenemedi: (.+)$'),
      (m) => 'Order status could not be updated: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Etiket baglantisi hazir: (.+)$'),
      (m) => 'Label link ready: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Etiket bağlantısı hazır: (.+)$'),
      (m) => 'Label link ready: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^(.+) kopyalandi$'),
      (m) => '${m.group(1)} copied',
    ),
    _TranslationRule(
      RegExp(r'^Durum güncellenemedi: (.+)$'),
      (m) => 'Status could not be updated: ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Toplama · (.+)$'),
      (m) => 'Picking · ${m.group(1)}',
    ),
    _TranslationRule(
      RegExp(r'^Son toplama: (.+)$'),
      (m) => 'Last picking: ${m.group(1)}',
    ),
    _TranslationRule(RegExp(r'^Raf: (.+)$'), (m) => 'Shelf: ${m.group(1)}'),
    _TranslationRule(RegExp(r'^₺(.+)$'), (m) => 'TRY ${m.group(1)}'),
    _TranslationRule(RegExp(r'^Veriler: (.+)$'), (m) => 'Data: ${m.group(1)}'),
    _TranslationRule(
      RegExp(r'^Fark: (.+)$'),
      (m) => 'Difference: ${m.group(1)}',
    ),
    _TranslationRule(RegExp(r'^SKU: (.+)$'), (m) => 'SKU: ${m.group(1)}'),
    _TranslationRule(RegExp(r'^SKU (.+)$'), (m) => 'SKU ${m.group(1)}'),
    _TranslationRule(RegExp(r'^(\d+) kg$'), (m) => '${m.group(1)} kg'),
  ];

  static const Map<String, String> _enMap = {
    'Marketplace Ops': 'Marketplace Ops',
    'Panel': 'Dashboard',
    'Siparişler': 'Orders',
    'Ürünler': 'Products',
    'Kargo': 'Shipping',
    'Kanallar': 'Channels',
    'Ayarlar': 'Settings',
    'Giriş yap': 'Sign in',
    'Çıkış yap': 'Sign out',
    'Vazgeç': 'Cancel',
    'Kaydet': 'Save',
    'Kaydediliyor...': 'Saving...',
    'Tekrar dene': 'Try again',
    'Tekrar yükle': 'Reload',
    'Yenile': 'Refresh',
    'Temizle': 'Clear',
    'Kapat': 'Close',
    'Sil': 'Delete',
    'Takip no': 'Tracking no',
    'Takip numarası': 'Tracking number',
    'Takip numarası gerekli': 'Tracking number is required',
    'Takip numarası kopyalandı': 'Tracking number copied',
    'Takip numarası güncellendi': 'Tracking number updated',
    'Takip numarası güncellenemedi': 'Tracking number could not be updated',
    'Kargo durumu güncellendi': 'Shipment status updated',
    'Kargo durumu güncellenemedi': 'Shipment status could not be updated',
    'Etiket bağlantısı alınamadı': 'Label link could not be retrieved',
    'Etiket': 'Label',
    'Teslim': 'Delivered',
    'İade/İptal': 'Return/Cancel',
    'Toplam': 'Total',
    'Bekleyen': 'Pending',
    'Yolda': 'In transit',
    'Fatura merkezi': 'Billing center',
    'Durum filtresi': 'Status filter',
    'Fatura akışı yüklenemedi': 'Billing flow could not be loaded',
    'Belge bulunamadı': 'Document not found',
    'Tümünü göster': 'Show all',
    'Belge oluşturulamadı': 'Document could not be created',
    'Siparişi kopyala': 'Copy order',
    'PDF bağlantısını kopyala': 'Copy PDF link',
    'Belge özeti': 'Document summary',
    'Cihaza kaydet': 'Save to device',
    'PDF kaydet': 'Save PDF',
    'Belge': 'Document',
    'Belge numarası': 'Document number',
    'E-belge oluşturma kuyruğunda': 'Queued for e-document creation',
    'Belge işlemi iptal edildi': 'Document process was cancelled',
    'Tüm belgeler': 'All documents',
    'Bekleyen akışı': 'Pending flow',
    'Kesilen belgeler': 'Issued documents',
    'Bekliyor': 'Pending',
    'Kesildi': 'Issued',
    'İptal': 'Cancelled',
    'PDF belgesi hazır': 'PDF document is ready',
    'Belge kesildi, PDF bekleniyor': 'Document issued, waiting for PDF',
    'PDF hazır': 'PDF ready',
    'Taslak': 'Draft',
    'Sipariş no kopyalandı': 'Order number copied',
    'Sipariş durumu güncellendi': 'Order status updated',
    'Durumu Değiştir': 'Change status',
    'Toplam Tutar': 'Total amount',
    'Sipariş Geçmişi': 'Order history',
    'Tüm akışı aç': 'Open full flow',
    'Kargo akışını aç': 'Open shipping flow',
    'İade alanını aç': 'Open returns area',
    'Arama veya filtreye uygun sipariş bulunamadı.':
        'No orders matched the search or filters.',
    'Sipariş no, müşteri, kanal veya ürün adı ara':
        'Search by order no, customer, channel or product name',
    'Ürün eklendi': 'Product added',
    'Ürün adı, SKU, kategori veya kanal ara':
        'Search product name, SKU, category or channel',
    'Ürün adı, SKU, kategori veya kanal ara...':
        'Search product name, SKU, category or channel...',
    'Stok yok': 'Out of stock',
    'Düşük stok': 'Low stock',
    'Sağlıklı stok': 'Healthy stock',
    'Stok hareketleri': 'Stock movements',
    'Eklenecek adet': 'Quantity to add',
    'Düşülecek adet': 'Quantity to remove',
    'Yeni stok değeri': 'New stock value',
    'Tedarik, iade girişi veya iç transfer için kullan.':
        'Use for supply, returns intake or internal transfer.',
    'Kayıp, hasar veya manuel düşüm için kullan.':
        'Use for loss, damage or manual deduction.',
    'Sayım sonrası stoğu doğrudan doğru değere sabitle.':
        'Set the stock directly to the correct value after counting.',
    'Geçerli bir sayı gir': 'Enter a valid number',
    '0 dışında bir değer gir': 'Enter a value other than 0',
    'Mevcut stoktan fazla düşemezsin':
        'You cannot remove more than current stock',
    'Kaynak': 'Source',
    'Kaynak zorunlu': 'Source is required',
    'Not (opsiyonel)': 'Note (optional)',
    'İşlemin nedenini veya ek bilgiyi yaz':
        'Write the reason for the action or extra details',
    'Örn: Sayım düzeltmesi': 'Example: Count adjustment',
    'Stok sayım': 'Stock count',
    'SKU / ürün adı / raf': 'SKU / product name / shelf',
    'Beklenen': 'Expected',
    'Sayım': 'Count',
    'Bu kriterde ürün bulunamadı': 'No products found for this filter',
    'Sayımı kaydet': 'Save count',
    'Toplama · ': 'Picking · ',
    'Toplama tamamlandı (mock).': 'Picking completed (mock).',
    'Depo – Toplama kuyruğu': 'Warehouse - Picking queue',
    'Toplanacak sipariş yok': 'No orders waiting for picking',
    'Toplanacak': 'To pick',
    'Toplanıyor': 'Picking',
    'Tamamlandı': 'Completed',
    'Son stok hareketleri': 'Recent stock movements',
    'Stok hareketi yok': 'No stock movements',
    'Toplam kayıt': 'Total records',
    'Depoya giriş': 'Warehouse inbound',
    'Satış düşümü': 'Sales deduction',
    'İade girişi': 'Return inbound',
    'Manuel düzeltme': 'Manual adjustment',
    'Toplu kargo işlemleri bir sonraki adımda bağlanacak.':
        'Bulk shipping actions will be connected in the next step.',
    'Sipariş no, takip no veya müşteri ara':
        'Search order no, tracking no or customer',
    'Taşıyıcı filtresini temizle': 'Clear carrier filter',
    'Kargo görünümü': 'Shipping view',
    'Taşıyıcı filtresi: ': 'Carrier filter: ',
    'Müşteri yok': 'No customer',
    'Kanallar yükleniyor...': 'Loading channels...',
    'Kanal eklendi': 'Channel added',
    'Örn: Trendyol, marketplace, hata': 'Example: Trendyol, marketplace, error',
    'Henüz senkron yapılmadı': 'No sync has been performed yet',
    'Akış stabil': 'Flow is stable',
    'Senkron sürüyor': 'Sync in progress',
    'Müdahale gerekli': 'Intervention required',
    'Bağlantı kapalı': 'Connection disabled',
    'Kanalı sil': 'Delete channel',
    'Kanalı düzenle': 'Edit channel',
    'Bağlantı başarılı': 'Connection successful',
    'Bağlantı testi başarısız': 'Connection test failed',
    'Kanal silinemedi': 'Channel could not be deleted',
    'Senkron bekleniyor': 'Waiting for sync',
    'Az önce': 'Just now',
    'Kanal canlı ve operasyon akışına dahil. Sipariş ve stok senkronu sağlıklı görünüyor.':
        'The channel is live and part of the operational flow. Order and stock sync looks healthy.',
    'Veri alışverişi sürüyor. Yoğun senkron döneminde kısa süreli gecikmeler görülebilir.':
        'Data exchange is in progress. Short delays may occur during heavy sync windows.',
    'Bağlantı hata durumunda. Sipariş ve stok doğruluğu için hızlı müdahale gerekli.':
        'The connection is in error state. Quick action is required for order and stock accuracy.',
    'Kanal devre dışı. Senkron akışı durmuş durumda ve yeni veri çekilmiyor.':
        'The channel is disabled. Sync has stopped and no new data is being pulled.',
    'Kanal adı gerekli': 'Channel name is required',
    'Kanal tipi gerekli': 'Channel type is required',
    'Örn: marketplace, retail, b2b': 'Example: marketplace, retail, b2b',
    'Panel hazırlanıyor': 'Preparing dashboard',
    'Panel yüklenemedi': 'Dashboard could not be loaded',
    'Sipariş akışına git': 'Open order flow',
    'Panel ayarları': 'Dashboard settings',
    'Ciro': 'Revenue',
    'Günaydın': 'Good morning',
    'İyi günler': 'Good afternoon',
    'İyi akşamlar': 'Good evening',
    'Şimdi': 'Now',
    'Yeni': 'New',
    'İşleme Alındı': 'Processing',
    'Taşıma Durumunda': 'In shipment',
    'Teslim Edildi': 'Delivered',
    'Yeniden Gönderim': 'Reshipment',
    'Askıda': 'On hold',
    'İade': 'Returned',
    'Beklemede': 'Pending',
    'Etiket Oluşturuldu': 'Label created',
    'Toplandı': 'Picked up',
    'Bağlı': 'Connected',
    'Bağlı değil': 'Disconnected',
    'Hata': 'Error',
    'Senkronize ediliyor': 'Syncing',
    'Diğer': 'Other',
    'E-fatura kullanmıyorum': 'I do not use e-invoice',
    'e-Arşiv': 'e-Archive',
    'e-Fatura + e-Arşiv': 'e-Invoice + e-Archive',
    'Sistem': 'System',
    'Açık': 'Light',
    'Koyu': 'Dark',
    'Hemen': 'Immediately',
    '5 dakika': '5 minutes',
    '15 dakika': '15 minutes',
    '1 saat': '1 hour',
    'Tema ve dil tercihleri kaydedildi': 'Theme and language preferences saved',
    'Dil tercihleri kaydedildi': 'Language preferences saved',
    'Tercihler kaydedilemedi': 'Preferences could not be saved',
    'Bildirim tercihleri kaydedildi': 'Notification preferences saved',
    'Güvenlik tercihleri kaydedildi': 'Security preferences saved',
    'Firma ayarları kaydedildi': 'Company settings saved',
    'Tema ve dil': 'Theme and language',
    'Dil': 'Language',
    'Arayüz görünümünü ve kullanıcı tercihlerini yönet.':
        'Manage interface appearance and user preferences.',
    'Uygulama dili tercihini yönet.':
        'Manage the application language preference.',
    'Tema ve dil akışı': 'Theme and language flow',
    'Dil akışı': 'Language flow',
    'Tema tercihi anında uygulamaya yansır. Dil tercihi cihaz içi kullanıcı seçimi olarak saklanır.':
        'Theme preference is applied instantly. Language preference is stored as an on-device user choice.',
    'Uygulama artık yalnızca açık tema kullanır. Bu ekranda sadece dil seçimi yönetilir.':
        'The app now uses only the light theme. Only language selection is managed on this screen.',
    'Tema modu': 'Theme mode',
    'Cihaz görünümünü takip eder.': 'Follows the device appearance.',
    'Açık yüzey ve yüksek görünürlük.': 'Bright surface and high visibility.',
    'Düşük ışıkta daha sakin görünüm.': 'A calmer look in low light.',
    'Dil tercihi': 'Language preference',
    'DİL TERCİHLERİ': 'LANGUAGE PREFERENCES',
    'Varsayılan operasyon dili': 'Default operation language',
    'Uluslararası ekip görünümü': 'International team view',
    'Doğruluk notu': 'Accuracy note',
    'Tema tercihi uygulama geneline uygulanır. Dil tercihi ise şu aşamada kullanıcı hesabı düzeyinde saklanır; tam çoklu dil altyapısı sonraki iterasyonda bu kayıt üzerinden beslenecek.':
        'Theme preference is applied app-wide. Language preference is currently stored at user level; full multilingual infrastructure will use this record in the next iteration.',
    'Dil tercihi kullanıcı hesabı düzeyinde saklanır. Uygulama genelinde koyu mod desteği kaldırılmıştır ve arayüz tek açık tema üzerinden çalışır.':
        'Language preference is stored at the user account level. Dark mode support has been removed across the app and the interface now runs on a single light theme.',
    'Tercihleri kaydet': 'Save preferences',
    'Açık arayüz': 'Light interface',
    'Uygulama artık yalnızca açık tema ile çalışır. Bu ekranda sadece aktif dil seçimi yönetilir.':
        'The app now runs only with the light theme. This screen manages only the active language selection.',
    'Açık tema sabit': 'Light theme fixed',
    'İngilizce': 'English',
    'Türkçe': 'Türkçe',
    'Firma': 'Company',
    'Bildirim': 'Notifications',
    'Tema': 'Theme',
    'Kontrol merkezi': 'Control center',
    'Firma ayarları': 'Company settings',
    'Bildirim tercihleri': 'Notification preferences',
    'Push ve e-posta akışları': 'Push and email flows',
    'Güvenlik': 'Security',
    'Biyometri, 2 adımlı doğrulama ve oturum':
        'Biometrics, 2-step verification and session',
    'Profil ve güven': 'Profile and trust',
    'Oturum e-postası': 'Session email',
    'Belge kuralı': 'Document rule',
    'Oturum zaman aşımı': 'Session timeout',
    'İletişim akışı': 'Communication flow',
    'Ana kanallar': 'Core channels',
    'Push bildirimleri': 'Push notifications',
    'E-posta bildirimleri': 'Email notifications',
    'Sipariş bildirimleri': 'Order notifications',
    'Yeni siparişler': 'New orders',
    'Durum değişiklikleri': 'Status changes',
    'İptal bildirimleri': 'Cancellation alerts',
    'Stok ve finans': 'Stock and finance',
    'Stok tükendi': 'Stock depleted',
    'Stok güncellemeleri': 'Stock updates',
    'Yeni ödemeler': 'New payments',
    'Fatura hatırlatmaları': 'Invoice reminders',
    'Günlük rapor': 'Daily report',
    'Gün sonu özetini üret.': 'Produce the end-of-day summary.',
    'Sistem bildirimi': 'System notifications',
    'Sistem güncellemeleri': 'System updates',
    'Güvenlik uyarıları': 'Security alerts',
    'Pazarlama e-postaları': 'Marketing emails',
    'Operasyonu tek merkezden yönet.': 'Run operations from a single center.',
    'Sipariş, ürün, kargo, kanal ve e-fatura süreçlerini aynı ekrandan yönetmek için güvenli oturum aç.':
        'Sign in securely to manage orders, products, shipping, channels and e-invoice processes from one screen.',
    'Canlı operasyon paneli': 'Live operations panel',
    'Supabase oturum': 'Supabase session',
    'Demo oturum': 'Demo session',
    'Sipariş akışı': 'Order flow',
    'Stok yönetimi': 'Stock management',
    'Kargo operasyonu': 'Shipping operations',
    'Belge doğruluğu': 'Document accuracy',
    'Çok kanallı merkez': 'Multi-channel center',
    'tek operasyonda kanal görünürlüğü':
        'channel visibility in one operation center',
    'Gerçek stok görünümü': 'True stock visibility',
    'ürün ve hareket takibi': 'product and movement tracking',
    'Hızlı karar alanı': 'Fast decision area',
    'sipariş ve uyarı sinyalleri': 'order and alert signals',
    'Güvenli giriş': 'Secure sign in',
    'Yetkili kullanıcı hesabınla oturum aç ve operasyon akışına devam et.':
        'Sign in with your authorized user account and continue the operational flow.',
    'Canlı kimlik doğrulama': 'Live authentication',
    'Gerçek kullanıcı oturumu ile giriş yapılır.':
        'Sign in with a real user session.',
    'Demo erişim modu': 'Demo access mode',
    'Test akışı için ön tanımlı kimlik bilgileri hazır.':
        'Predefined credentials are ready for test flow.',
    'E-posta': 'Email',
    'Geçerli bir e-posta gir': 'Enter a valid email',
    'E-posta gerekli': 'Email is required',
    'Şifre': 'Password',
    'Şifre gerekli': 'Password is required',
    'Şifre çok kısa': 'Password is too short',
    'Şifrenizi girin': 'Enter your password',
    'Kimlik doğrulama Supabase ile korunuyor.':
        'Authentication is protected by Supabase.',
    'Demo mod açık. Varsayılan hesapla giriş yapabilirsin.':
        'Demo mode is active. You can sign in with the default account.',
    'Korunan oturum': 'Protected session',
    'Hazır demo hesabı': 'Ready demo account',
    'Operasyon paneline gir': 'Enter operations panel',
    'Bu alan yalnızca yetkili ekip üyeleri içindir. Giriş hareketleri ve oturum tokenları güvenli depolama ile korunur.':
        'This area is for authorized team members only. Sign-in activity and session tokens are protected by secure storage.',
    'Oturum durumu kontrol ediliyor': 'Checking session status',
    'Sipariş, ürün, kargo ve finans operasyonları için tek merkez.':
        'One center for order, product, shipping and finance operations.',
    'Kullanıcı': 'User',
    'Giriş başarısız: Sunucu token döndürmedi.':
        'Sign-in failed: the server did not return a token.',
    'Beklenmeyen login cevabı alındı.': 'Unexpected login response received.',
    'Giriş yapılamadı': 'Sign-in failed',
    'Supabase oturumu başlatılamadı.': 'Supabase session could not be started.',
    'Supabase giriş hatası': 'Supabase sign-in error',
    'Oturum bulunamadı. Tekrar giriş yapın.':
        'Session not found. Please sign in again.',
    'Kimlik bilgisi eksik': 'Identity information is missing',
    'Kimlik/VKN eksik': 'Identity / tax number missing',
    'Analitik & Raporlar': 'Analytics & Reports',
    'Arama ve filtreler': 'Search and filters',
    'Arama ve görünüm kontrolü': 'Search and view controls',
    'Arama ve stok filtreleri': 'Search and stock filters',
    'Arayüz görünümü': 'Interface appearance',
    'Az önce güncellendi': 'Updated just now',
    'Belge Akışı': 'Document flow',
    'Belge akışı tek ekranda': 'Manage document flow on one screen',
    'Belge ve kurumsal kimlik alanlarını düzenle.':
        'Edit document and company identity fields.',
    'Bildirim merkezi': 'Notification center',
    'Bu görünümde kargo kaydı yok': 'No shipment records in this view',
    'Bugün': 'Today',
    'Bugünkü sipariş akışı tek bakışta netleşsin.':
        'Get a clear view of today’s order flow at a glance.',
    'CANLI OPERASYON': 'LIVE OPERATIONS',
    'Daha eski siparişleri de listele': 'Include older orders too',
    'Fark: \$diffText': 'Difference: \$diffText',
    'Fatura Merkezi': 'Billing Center',
    'Güvenlik yüzeyi': 'Security surface',
    'Henüz sipariş görünmüyor': 'No visible orders yet',
    'Hızlı kategori seçimi': 'Quick category selection',
    'Hızlı seçim': 'Quick selection',
    'KATALOG KOMUTA': 'CATALOG COMMAND',
    'Kanal adı, tip veya bağlantı durumu ile arama yap.':
        'Search by channel name, type or connection status.',
    'Kanal aksiyonları': 'Channel actions',
    'Kanal ekle': 'Add channel',
    'Kanal merkezi': 'Channel center',
    'Kanallar yüklenemedi': 'Channels could not be loaded',
    'Kargo Merkezi': 'Shipping Center',
    'Aras Kargo': 'Aras Cargo',
    'MNG Kargo': 'MNG Cargo',
    'PTT Kargo': 'PTT Cargo',
    'Yurtiçi Kargo': 'Yurtici Cargo',
    'Trendyol Express': 'Trendyol Express',
    'HepsiJet': 'HepsiJet',
    'Kargo firması filtreleri': 'Carrier filters',
    'Kargo verisi alınamadı': 'Shipping data could not be retrieved',
    'Kritik Uyarılar': 'Critical alerts',
    'Kritik stok': 'Critical stock',
    'Müdahale radarında öne çıkan kümeler':
        'Highlighted groups on the intervention radar',
    'OPERASYON PANELİ': 'OPERATIONS DASHBOARD',
    'Oturum ve veri görünürlüğü tercihlerini yönet.':
        'Manage session and data visibility preferences.',
    'Oturumu kapatmak istediğine eminsen devam et.':
        'Continue if you are sure you want to sign out.',
    'PDF oluşturulamadı': 'PDF could not be created',
    'Raf: \${item.location}': 'Shelf: \${item.location}',
    'SHIPMENT COMMAND': 'SHIPMENT COMMAND',
    'Satış Kanalları': 'Sales Channels',
    'Sipariş Merkezi': 'Order Center',
    'Sipariş verisi alınamadı': 'Order data could not be retrieved',
    'Son 30 gün': 'Last 30 days',
    'Son 7 gün': 'Last 7 days',
    'Stok değişikliğini uygula': 'Apply stock change',
    'Stok güncelle': 'Update stock',
    'Stok hareketleri alınamadı': 'Stock movements could not be loaded',
    'Stok normal': 'Stock normal',
    'Takip kodu bekleniyor': 'Waiting for tracking code',
    'Toplama kuyruğu yüklenemedi': 'Picking queue could not be loaded',
    'Toplu işlem': 'Bulk action',
    'Uygun kanal bulunamadı': 'No matching channels found',
    'Veri uyarıları': 'Data warnings',
    'Versiyon 1.0.0': 'Version 1.0.0',
    'WAREHOUSE TRAIL': 'WAREHOUSE TRAIL',
    'Yeni stok görünümü': 'New stock overview',
    'Zaman Aralığı': 'Time Range',
    'Ölçü bekleniyor': 'Measurement pending',
    'Örn: TRK-2026-0001': 'Example: TRK-2026-0001',
    'Örn: Çorum': 'Example: Corum',
    'Özet KPI\'lar': 'Summary KPIs',
    'Ülke': 'Country',
    'Ürün akışı alınamadı': 'Product data could not be loaded',
    'SKU kopyalandı': 'SKU copied',
    '6 ay sınırını kaldır': 'Remove 6-month limit',
    'İl': 'City',
    'İletişim ve operasyon uyarılarını yönet.':
        'Manage communication and operations alerts.',
    'İlk ürün': 'First item',
    'Geri': 'Back',
    'Aksiyon': 'Action',
    'Anlık': 'Instant',
    'Operasyon ekibi': 'Operations team',
    'Komuta kartları': 'Command cards',
    'Günlük akışı tek ekranda yönet': 'Manage the daily flow on one screen',
    'Sipariş, stok, kanal ve e-belge operasyonlarını doğrudan panelden aç.':
        'Open order, stock, channel and e-document operations directly from the dashboard.',
    'Operasyon radarı': 'Operations radar',
    'Bugünü bozan sinyaller önce görünsün':
        'Let the signals disrupting today appear first',
    'Panel, tamamlanması gereken işleri ve riskleri en yukarı alır.':
        'The dashboard brings pending work and risks to the top.',
    'Trafiğin ritmi': 'Traffic rhythm',
    'Sipariş ivmesini hızlı oku': 'Read the order momentum quickly',
    'Son günlerdeki sipariş hacmini bugünün ciro verisiyle birlikte oku.':
        'Read recent order volume together with today\'s revenue.',
    'Son siparişler': 'Recent orders',
    'Kritik siparişler görüş alanında kalsın': 'Keep critical orders in view',
    'Son hareketleri ve sipariş durumlarını ekrana dağılmadan takip et.':
        'Follow recent activity and order statuses without clutter.',
    'Tümünü gör': 'See all',
    'Stok baskısı': 'Stock pressure',
    'Düşük stok riskleri': 'Low stock risks',
    'Eşik altına düşen SKUları ve risk seviyelerini öne çıkar.':
        'Highlight SKUs below threshold and their risk levels.',
    'Envanter': 'Inventory',
    'Kanal sağlığı': 'Channel health',
    'Pazar yeri bağlantılarını izle': 'Monitor marketplace connections',
    'Bağlı kanalların son senkron zamanını ve açık issue sayısını tek listede topla.':
        'Collect the last sync time and open issue count of connected channels in one list.',
    'Aktivite zamanı': 'Activity timeline',
    'Ağırlık yok': 'No weight',
    'Ekip ve sistem hareketleri': 'Team and system activity',
    'Paneldeki kritik aksiyonları sıralı bir zaman akışında takip et.':
        'Track critical dashboard actions in a chronological flow.',
    'Ticari özet': 'Commercial summary',
    'En çok satan ürünler': 'Top selling products',
    'Hangi SKUlar ciroyu taşıyor, hangi kanal öne çıkıyor hızlı gör.':
        'See quickly which SKUs drive revenue and which channel stands out.',
    'Bekleyen ve kesilen e-belgeleri aç': 'Open pending and issued e-documents',
    'Firma, entegrasyon ve bildirimler':
        'Company, integrations and notifications',
    'Sevkiyat basıncı': 'Shipment pressure',
    'Bugün paketlenmesi gereken sipariş sayısı.':
        'Number of orders that need to be packed today.',
    'Eşik altına inen ürünleri hızlıca ayıkla.':
        'Isolate products below threshold quickly.',
    'Acil issue': 'Urgent issue',
    'Yeni sipariş bulunmuyor.': 'No new orders found.',
    'Pazar yeri bağlantısı bulunmuyor.': 'No marketplace connection found.',
    'Kaydedilmiş aktivite yok.': 'No recorded activity.',
    'Henüz satış verisi yok.': 'No sales data yet.',
    'Veri yetersiz': 'Insufficient data',
    'Bugünün sipariş, stok, kanal ve belge operasyonlarını tek bakışta yönet.':
        'Manage today\'s order, stock, channel and document operations at a glance.',
    'Bugünkü ciro': 'Today\'s revenue',
    'Ortalama sepet': 'Average basket',
    'Bugünkü sipariş': 'Today\'s orders',
    'Grafik verisi bulunmuyor.': 'No chart data available.',
    'Tüm siparişler': 'All orders',
    'Yeni, hazırlanan ve tamamlanan tüm akışı tek ekranda aç.':
        'Open the full flow of new, preparing and completed orders on one screen.',
    'Genel liste ve detay akışı': 'General list and detail flow',
    'Kargo aşamasındakiler': 'In shipping',
    'Taşıma ve yeniden gönderim sürecindeki siparişleri yönet.':
        'Manage orders in shipment and reshipment processes.',
    'İptal edilenler': 'Cancelled orders',
    'Gelir kaybı ve iptal nedenleri için hızlı takip alanı.':
        'A quick tracking area for revenue loss and cancellation reasons.',
    'İptal sonrası aksiyon takibi': 'Post-cancellation action tracking',
    'İade işlemleri': 'Return operations',
    'İade talebi, kabul ve ters lojistik sürecini topla.':
        'Bring together return requests, approvals and reverse logistics.',
    'Yeni sipariş': 'New order',
    'İlk işleme alınacak akış': 'Flow to be processed first',
    'Hazırlanan': 'Preparing',
    'Paketleme ve etiket aşaması': 'Packing and labeling stage',
    'Müdahale bekleyen sipariş': 'Order waiting for intervention',
    'Sipariş akışını, riskleri ve hızla açman gereken alanları tek ekranda topla.':
        'Bring the order flow, risks and priority areas onto one screen.',
    'Veri yenilenirken sorun oluştu. Son başarılı sipariş listesi gösteriliyor.':
        'A problem occurred while refreshing data. The last successful order list is shown.',
    'Akış alanları': 'Flow areas',
    'Duruma göre ayrılmış alanlara gir ve ekibin hangi blokta çalışacağını hızla netleştir.':
        'Enter status-based areas and quickly clarify where the team should work.',
    'Canlı sinyal': 'Live signal',
    'Öncelikli operasyon baskısı': 'Priority operational pressure',
    'Ekibin ilk bakması gereken sipariş kümeleri burada öne çıkar.':
        'The order groups your team should check first are highlighted here.',
    'Yakın zamanda işlenen siparişler': 'Recently handled orders',
    'Hızlı kontrol için en son açılan siparişleri burada tutuyoruz.':
        'We keep the most recently opened orders here for quick review.',
    'Siparişlerin dağıldığı alanlar': 'Where orders are distributed',
    'Hangi kanalın daha yoğun sipariş ürettiğini tek bakışta izle.':
        'See at a glance which channel produces more orders.',
    'Toplam sipariş': 'Total orders',
    'Bekleyen iş': 'Pending work',
    'Bugün ciro': 'Revenue today',
    'Bugün açılan': 'Opened today',
    'Kritik müdahale': 'Critical intervention',
    'Sevkiyat baskısı, askıda kalan işler ve yeni sipariş temposu aynı blokta görünür olsun.':
        'Let shipment pressure, on-hold work and new order pace appear in the same block.',
    'Sunucudan veri gelmedi. Yeniden deneyerek ekranı tazeleyebilirsin.':
        'No data came from the server. You can refresh the screen by trying again.',
    'Kanal bağlantıları veri göndermeye başladığında bu alan otomatik dolacak.':
        'This area will fill automatically when channel connections start sending data.',
    'Sevkiyat hattı': 'Shipment line',
    'Taşıma ve yeniden gönderim akışındaki siparişleri tek ekranda sıkı şekilde yönet.':
        'Manage orders in shipment and reshipment flow tightly on one screen.',
    'Kargo aşamasında sipariş görünmüyor.':
        'No orders are visible in the shipping stage.',
    'Kayıp kontrolü': 'Loss control',
    'İptal siparişleri, kaybedilen gelir ve operasyonel kırılmaları aynı alanda izle.':
        'Monitor cancelled orders, lost revenue and operational breaks in the same area.',
    'İptal edilmiş sipariş görünmüyor.': 'No cancelled orders are visible.',
    'Ters lojistik': 'Reverse logistics',
    'İade hareketlerini, geri dönüş baskısını ve işlem hacmini net biçimde takip et.':
        'Track return activity, return pressure and processing volume clearly.',
    'İade işlemi görünmüyor.': 'No return activity is visible.',
    'Genel akış': 'Overall flow',
    'Sipariş akışının tamamını; yeni, işlenen, taşınan ve tamamlanan tüm hatlarıyla gör.':
        'See the full order flow with all lines: new, processing, shipped and completed.',
    'Sipariş bulunamadı.': 'No orders found.',
    'Kargoda': 'In transit',
    'Bugün sevk': 'Shipped today',
    'İptal kayıt': 'Cancelled records',
    'İptal tutarı': 'Cancelled amount',
    'Bugün iptal': 'Cancelled today',
    'İade kayıt': 'Return records',
    'İade tutarı': 'Return amount',
    'Bugün iade': 'Returned today',
    'Görünen': 'Visible',
    'İptal adedi': 'Cancellation count',
    'İade adedi': 'Return count',
    'Askıda risk': 'On-hold risk',
    'Sipariş akışı alınamadı': 'Order flow could not be loaded',
    'Son yenilemede sorun oluştu. Elde kalan son sipariş verisi gösteriliyor.':
        'A problem occurred during the last refresh. The latest available order data is shown.',
    'Canlı liste': 'Live list',
    'Her kart sipariş numarası, kanal, müşteri, ürün yükü ve tutar bilgisini birlikte gösterir.':
        'Each card shows order number, channel, customer, item load and amount together.',
    'Filtreleri gevşeterek veya tarih sınırını kaldırarak daha geniş sonuç görebilirsin.':
        'You can see broader results by relaxing filters or removing the date limit.',
    'Görünen ürün': 'Visible products',
    'Katalog akışı': 'Catalog flow',
    'Ürün görünümü': 'Product view',
    'Kartlarda stok seviyesi, kanal yoğunluğu, kategori ve birim fiyat birlikte görünür.':
        'Cards show stock level, channel density, category and unit price together.',
    'Aramaya veya stok filtresine uygun ürün bulunamadı.':
        'No products matched the search or stock filter.',
    'Bu görünümde ürün bulunmuyor.': 'No products are visible in this view.',
    'Katalog, stok riski ve kanal kapsamasını tek yüzeyde yönet.':
        'Manage catalog, stock risk and channel coverage from one surface.',
    'Stok baskısı ve ürün hacmi tek bakışta netleşsin.':
        'Make stock pressure and product volume clear at a glance.',
    'Düşük stok, stoksuz ürün ve toplam envanter değeri aynı blokta görünür olsun.':
        'Let low stock, out-of-stock products and total inventory value appear in the same block.',
    'Toplam ürün': 'Total products',
    'Envanter değeri': 'Inventory value',
    'Tüm stok': 'All stock',
    'Son yenilemede sorun oluştu. Elde kalan son ürün verisi gösteriliyor.':
        'A problem occurred during the last refresh. The latest available product data is shown.',
    'Arama ve stok filtresini gevşeterek daha geniş ürün sonucu görebilirsin.':
        'You can see more products by relaxing the search and stock filter.',
    'Stok güncellendi': 'Stock updated',
    'Stok güncellendi, hareket kaydı yazılamadı':
        'Stock updated, but the movement record could not be written',
    'Manuel stok güncelleme': 'Manual stock update',
    'Stok güncellenemedi': 'Stock could not be updated',
    'Mevcut stok': 'Current stock',
    'Yeni stok': 'New stock',
    'Güncelleme tipi': 'Update type',
    'Stok ekle': 'Add stock',
    'Stok düş': 'Decrease stock',
    'Sabit sayıya çek': 'Set exact quantity',
    'Detaylar': 'Details',
    'Belirtilmemiş': 'Not specified',
    'Kanal bazlı stok ve fiyat': 'Channel-based stock and price',
    'Bu ürün için henüz kanal bazlı stok ve fiyat bilgisi eşleşmedi.':
        'Channel-based stock and price data is not matched for this product yet.',
    'Son yenilemede sorun oluştu. Son kargo kayıtları gösteriliyor.':
        'A problem occurred during the last refresh. The latest shipping records are shown.',
    'Canlı sevkiyat': 'Live shipment',
    'Sadece belirli taşıyıcıların kayıtlarını görmek için seçim yap.':
        'Select to view only certain carriers.',
    'Sevkiyat akışını, taşıyıcı yükünü ve teslim baskısını tek ekranda yönet.':
        'Manage shipping flow, carrier load and delivery pressure on one screen.',
    'Teslim baskısı ve kargo dağılımı tek bakışta görünsün.':
        'Let delivery pressure and shipping distribution be visible at a glance.',
    'Bekleyen etiketler, yoldaki gönderiler ve tamamlanan akışları üst blokta topla.':
        'Gather pending labels, in-transit shipments and completed flows in the top block.',
    'Durum veya taşıyıcı filtresini temizleyerek daha geniş sonuç görebilirsin.':
        'You can see broader results by clearing the status or carrier filter.',
    'Takip numarasını kaydet': 'Save tracking number',
    'Taşıyıcıdan gelen takip kodunu güncelle.':
        'Update the tracking code received from the carrier.',
    'Gönderiyi yeni operasyon aşamasına taşı.':
        'Move the shipment to the next operational stage.',
    'Gönderi henüz etiketlenmedi. Takip kodu ve taşıyıcı teyidi bekleniyor.':
        'The shipment is not labeled yet. Tracking code and carrier confirmation are pending.',
    'Etiket üretildi. Paket çıkış hazırlığında tutuluyor.':
        'The label has been created. The package is being kept ready for dispatch.',
    'Taşıyıcı paketi teslim aldı. İlk aktarma bilgisi bekleniyor.':
        'The carrier has picked up the package. The first transfer update is pending.',
    'Gönderi dağıtım ağı içinde ilerliyor. Teslimata yaklaşan aşamada.':
        'The shipment is moving through the delivery network. It is approaching delivery.',
    'Gönderi alıcıya teslim edildi. Operasyon akışı tamamlandı.':
        'The shipment has been delivered to the recipient. The operation flow is complete.',
    'Gönderi iade sürecine döndü. Ters lojistik kontrolü gerekiyor.':
        'The shipment has entered the return process. Reverse logistics control is required.',
    'Gönderi iptal edildi. Yeni sevkiyat oluşturulmadan devam edilmemeli.':
        'The shipment was cancelled. Do not continue without creating a new shipment.',
    'Durum güncelle': 'Update status',
    'Aşama': 'Stage',
    'Sevkiyat dosyası': 'Shipment file',
    'Gönderi profili': 'Shipment profile',
    'Sipariş, alıcı ve taşıyıcı bilgileri tek akış içinde tutulur.':
        'Order, recipient and carrier data are kept in one flow.',
    'Sipariş numarası': 'Order number',
    'Taşıyıcı': 'Carrier',
    'Alıcı bilgisi bekleniyor': 'Recipient information pending',
    'Operasyon akışı': 'Operational flow',
    'Takip güncelle': 'Update tracking',
    'Durum zaman çizgisi': 'Status timeline',
    'Müşteri bilgisi bekleniyor': 'Customer information pending',
    'Kanal silindi': 'Channel deleted',
    'Kanal güncellendi': 'Channel updated',
    'Son yenilemede entegrasyonların bir kısmı alınamadı. Mevcut kanal listesi gösteriliyor.':
        'Some integrations could not be fetched during the last refresh. The current channel list is shown.',
    'Entegrasyon ağı': 'Integration network',
    'Durum, son senkron, bağlantı tipi ve aktiflik bilgisi aynı kartta görünür.':
        'Status, last sync, connection type and activity are visible on the same card.',
    'Entegrasyonların sağlığını izle, filtrele ve aksiyona dönüştür.':
        'Monitor integrations, filter them and turn them into action.',
    'Aktif bağlantılar, senkron baskısı ve entegrasyon riski tek akışta yönetilir.':
        'Active connections, sync pressure and integration risk are managed in one flow.',
    'Akışta': 'In flow',
    'Kanal güncellenemedi': 'Channel could not be updated',
    'Kanal eklenemedi': 'Channel could not be added',
    'Kanal adı girilmedi': 'Channel name not entered',
    'Kanal tipi bekleniyor': 'Channel type pending',
    'Kanal kaydını güncelle ve operasyon durumunu doğrula.':
        'Update the channel record and verify the operational status.',
    'Yeni satış kanalını sisteme ekle ve başlangıç durumunu ayarla.':
        'Add a new sales channel to the system and set its initial status.',
    'Değişiklikleri kaydet': 'Save changes',
    'Kanalı oluştur': 'Create channel',
    'Kanal kimliği': 'Channel identity',
    'Yalnızca gerçek kanal kayıt alanları düzenlenir; sahte entegrasyon verisi üretilmez.':
        'Only real channel record fields are edited; no fake integration data is generated.',
    'Kanal adı': 'Channel name',
    'Örn: Trendyol / Amazon / Hepsiburada':
        'Example: Trendyol / Amazon / Hepsiburada',
    'Bağlantı durumu': 'Connection status',
    'API anahtarı, secret veya sağlayıcı bazlı gizli alanlar bu formda tutulmaz. Bu ekran yalnızca uygulama içindeki kanal kaydını yönetir.':
        'API keys, secrets or provider-specific secure fields are not stored in this form. This screen manages only the in-app channel record.',
    'Kanal liste ve senkron akışına dahil edilir.':
        'The channel is included in the list and sync flow.',
    'Kanal kayıtlı kalır ancak aktif operasyon listesine girmez.':
        'The channel remains saved but does not enter the active operations list.',
    'Bu ekranda gerçek veri akışını bozmayacak işlemler sunulur.':
        'This screen offers actions that do not disrupt the real data flow.',
    'Canlılık': 'Freshness',
    'Gerçek kanal kaydı, durum ve senkron zamanı bu yüzeyde toplanır.':
        'The real channel record, status and sync time are collected on this surface.',
    'Bağlantı testi': 'Connection test',
    'Veri doğruluğu notu': 'Data accuracy note',
    'Bu ekran yalnızca uygulamadaki kanal kaydını yönetir. API anahtarları ve sağlayıcı bazlı gizli bilgiler burada sahte olarak tutulmaz; gerçek entegrasyon katmanında yönetilir.':
        'This screen only manages the in-app channel record. API keys and provider-specific secrets are not stored here as fake data; they are managed in the real integration layer.',
    'Test ediliyor': 'Testing',
    'Firma ayarı eksik': 'Company setting missing',
    'Belge ayarı yok': 'No document setting',
    'Eksik': 'Missing',
    'Hazır': 'Ready',
    'Firma, belge, bildirim ve cihaz güvenliği tek merkezden yönetilir.':
        'Company, document, notification and device security are managed from one center.',
    'Tema anında uygulanır': 'Theme is applied instantly',
    'Sistem notları': 'System notes',
    'Bu alan hesap oturumu ve cihaz tercihlerini özetler.':
        'This area summarizes account session and device preferences.',
    'Mevcut cihaz oturumunu güvenli şekilde kapat.':
        'Securely close the current device session.',
    'Bildirim ağı': 'Notification network',
    'Sipariş, stok, finans ve sistem uyarıları ayrı bloklarda yönetilir.':
        'Order, stock, finance and system alerts are managed in separate blocks.',
    'Mobil uygulama uyarılarını aç.': 'Enable mobile app alerts.',
    'Kritik olayları e-posta ile ilet.': 'Send critical events by email.',
    'Yeni sipariş geldiğinde anlık uyarı üret.':
        'Create an instant alert when a new order arrives.',
    'Sipariş akışındaki kritik geçişleri izle.':
        'Monitor critical transitions in the order flow.',
    'İptal durumlarında operasyonu haberdar et.':
        'Notify operations in cancellation cases.',
    'Stok sıfırlandığında müdahale oluştur.':
        'Create intervention when stock reaches zero.',
    'Elle yapılan stok değişimlerini izle.': 'Track manual stock changes.',
    'Tahsilat akışını bildirimle takip et.':
        'Track collection flow with notifications.',
    'Belge ve ödeme tarihlerini anımsat.': 'Remind document and payment dates.',
    'Yeni sürüm ve bakım notlarını bildir.':
        'Notify about new versions and maintenance notes.',
    'Oturum ve erişim risklerini bildir.': 'Notify session and access risks.',
    'Tanıtım ve kampanya iletilerini al.':
        'Receive promotional and campaign messages.',
    'Sipariş, stok, finans ve sistem olayları için hangi kanalların aktif olacağını belirle.':
        'Choose which channels will be active for order, stock, finance and system events.',
    'Depolar': 'Warehouses',
    'Çoklu depo stoğunu ve transfer baskısını izle':
        'Monitor multi-warehouse stock and transfer pressure',
    'Depo ağı': 'Warehouse network',
    'Depo portföyü': 'Warehouse portfolio',
    'Her depo için stok, rezerv, giriş ve transfer baskısını aynı akışta izle.':
        'Track stock, reservations, inbound flow and transfer pressure for each warehouse in one flow.',
    'Depo merkezi': 'Warehouse center',
    'Çoklu depo stoğunu, rezervleri ve tedarik baskısını tek yüzeyde tut.':
        'Keep multi-warehouse stock, reservations and supply pressure on one surface.',
    'Kullanılabilir': 'Available',
    'Rezerve': 'Reserved',
    'Depo aksiyonları': 'Warehouse actions',
    'Toplama ve sayım akışına doğrudan bu merkezden geç.':
        'Jump directly into picking and counting flows from this center.',
    'Depo verisi alınamadı': 'Warehouse data could not be loaded',
    'Henüz depo görünmüyor': 'No warehouses visible yet',
    'Supabase tarafında warehouses ve inventory_balances kayıtları oluştuğunda bu ekran otomatik dolacak.':
        'This screen will populate automatically once warehouses and inventory_balances records exist in Supabase.',
    'Depo bazlı stok': 'Warehouse stock',
    'Bu ürünün stok, rezerv ve giriş baskısını depo kırılımında izle.':
        'Track this product\'s stock, reservations and inbound pressure by warehouse.',
    'Depo bazlı kayıt yok': 'No warehouse records',
    'Bu ürün için henüz depo bakiyesi görünmüyor.':
        'No warehouse balance is visible for this product yet.',
    'Depo stokları alınamadı': 'Warehouse stocks could not be loaded',
    'Yeniden sipariş eşiğinde': 'At reorder threshold',
    'Lokasyonlar': 'Locations',
    'Ağ': 'Network',
    'Giriş': 'Inbound',
    'Canlı': 'Live',
    'Satın alma': 'Purchasing',
    'Transfer': 'Transfer',
    'Varsayılan': 'Default',
    'Yeterli depo stoğu bulunamadı.': 'Not enough warehouse stock available.',
  };
}

class _TranslationRule {
  const _TranslationRule(this.pattern, this.resolve);

  final RegExp pattern;
  final String Function(RegExpMatch match) resolve;
}
