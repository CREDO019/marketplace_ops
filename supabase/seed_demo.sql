-- Demo veri (orders + products)
-- SQL Editor'da çalıştırılabilir.
-- İlk kullanıcıyı hedefler; farklı kullanıcı için user_id'yi değiştir.

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.orders (
  user_id,
  external_order_no,
  channel,
  customer_name,
  total_amount,
  status,
  items
)
select
  me.id,
  v.external_order_no,
  v.channel,
  v.customer_name,
  v.total_amount,
  v.status,
  v.items
from me
cross join (
  values
    (
      'MP-2001',
      'Trendyol',
      'Test Müşteri',
      499.90,
      'new',
      '[{"id":1,"sku":"SKU-001","name":"Demo Ürün 1","quantity":2,"price":249.95}]'::jsonb
    ),
    (
      'MP-2002',
      'Amazon',
      'Test Müşteri 2',
      1299.00,
      'shipped',
      '[{"id":1,"sku":"SKU-002","name":"Demo Ürün 2","quantity":1,"price":1299}]'::jsonb
    )
) as v(external_order_no, channel, customer_name, total_amount, status, items)
on conflict (user_id, external_order_no) do update
set
  channel = excluded.channel,
  customer_name = excluded.customer_name,
  total_amount = excluded.total_amount,
  status = excluded.status,
  items = excluded.items;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.products (
  user_id,
  sku,
  name,
  category,
  total_stock,
  base_price,
  channel_stocks
)
select
  me.id,
  v.sku,
  v.name,
  v.category,
  v.total_stock,
  v.base_price,
  v.channel_stocks
from me
cross join (
  values
    (
      'SKU-9001',
      'Demo Ürün A',
      'Elektronik',
      25,
      799.90,
      '[{"channelName":"Trendyol","isActive":true,"stock":10,"price":809.90},{"channelName":"Amazon","isActive":true,"stock":15,"price":799.90}]'::jsonb
    ),
    (
      'SKU-9002',
      'Demo Ürün B',
      'Ev & Yaşam',
      8,
      299.00,
      '[{"channelName":"Hepsiburada","isActive":true,"stock":5,"price":309.00},{"channelName":"N11","isActive":true,"stock":3,"price":299.00}]'::jsonb
    )
) as v(sku, name, category, total_stock, base_price, channel_stocks)
on conflict (user_id, sku) do update
set
  name = excluded.name,
  category = excluded.category,
  total_stock = excluded.total_stock,
  base_price = excluded.base_price,
  channel_stocks = excluded.channel_stocks;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
src as (
  select
    o.id::text as order_id,
    o.external_order_no as order_no,
    o.customer_name
  from public.orders o
  join me on me.id = o.user_id
  where o.external_order_no in ('MP-2001', 'MP-2002')
)
insert into public.shipments (
  user_id,
  order_id,
  order_no,
  carrier,
  tracking_number,
  status,
  label_url,
  customer_name,
  weight,
  desi,
  metadata
)
select
  me.id,
  s.order_id,
  s.order_no,
  case when s.order_no = 'MP-2001' then 'MNG' else 'ARAS' end,
  case when s.order_no = 'MP-2001' then 'MNG123456789' else 'ARAS987654321' end,
  case when s.order_no = 'MP-2001' then 'in_transit' else 'delivered' end,
  'https://example.com/labels/' || s.order_no || '.pdf',
  s.customer_name,
  case when s.order_no = 'MP-2001' then 2.5 else 1.8 end,
  case when s.order_no = 'MP-2001' then '3' else '2' end,
  '{}'::jsonb
from me
join src s on true
on conflict (user_id, order_id) do update
set
  carrier = excluded.carrier,
  tracking_number = excluded.tracking_number,
  status = excluded.status,
  label_url = excluded.label_url,
  customer_name = excluded.customer_name,
  weight = excluded.weight,
  desi = excluded.desi,
  metadata = excluded.metadata;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.channels (
  user_id,
  name,
  type,
  status,
  is_active,
  last_sync_at
)
select
  me.id,
  v.name,
  'marketplace',
  v.status,
  v.is_active,
  v.last_sync_at
from me
cross join (
  values
    ('Trendyol', 'connected', true, now() - interval '5 minutes'),
    ('N11', 'connected', true, now() - interval '12 minutes'),
    ('Hepsiburada', 'error', true, now() - interval '1 hour'),
    ('Amazon', 'disconnected', false, now() - interval '8 hours')
) as v(name, status, is_active, last_sync_at)
on conflict (user_id, name) do update
set
  type = excluded.type,
  status = excluded.status,
  is_active = excluded.is_active,
  last_sync_at = excluded.last_sync_at;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.company_settings (
  user_id,
  tenant_id,
  company_name,
  tax_number,
  tax_office,
  address,
  city,
  country,
  e_invoice_type,
  einvoice_provider,
  auto_invoice_for_marketplace_orders
)
select
  me.id,
  1,
  'Demo Firma A.Ş.',
  '1234567890',
  'Çorum',
  'Gazi Caddesi No:10 D:3',
  'Çorum',
  'Türkiye',
  'e_invoice_and_archive',
  'Kolaysoft',
  true
from me
on conflict (user_id) do update
set
  tenant_id = excluded.tenant_id,
  company_name = excluded.company_name,
  tax_number = excluded.tax_number,
  tax_office = excluded.tax_office,
  address = excluded.address,
  city = excluded.city,
  country = excluded.country,
  e_invoice_type = excluded.e_invoice_type,
  einvoice_provider = excluded.einvoice_provider,
  auto_invoice_for_marketplace_orders =
      excluded.auto_invoice_for_marketplace_orders;

-- Geriye donuk uyumluluk: eski invoices tablosunda yeni e-belge alanlari yoksa ekle.
alter table if exists public.invoices
  add column if not exists buyer_identity_number text,
  add column if not exists buyer_identity_scheme text,
  add column if not exists buyer_address text,
  add column if not exists buyer_city text,
  add column if not exists buyer_country text default 'Turkiye',
  add column if not exists buyer_email text,
  add column if not exists ettn uuid,
  add column if not exists document_profile text default 'EARSIVFATURA',
  add column if not exists invoice_type_code text default 'SATIS',
  add column if not exists currency_code text default 'TRY';

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.notification_settings (
  user_id,
  push_notifications,
  email_notifications,
  new_orders,
  order_status_change,
  order_cancellation,
  low_stock,
  out_of_stock,
  stock_updates,
  new_payments,
  invoice_reminders,
  daily_reports,
  system_updates,
  security_alerts,
  marketing_emails
)
select
  me.id,
  true,
  true,
  true,
  true,
  true,
  true,
  true,
  false,
  true,
  true,
  false,
  true,
  true,
  false
from me
on conflict (user_id) do update
set
  push_notifications = excluded.push_notifications,
  email_notifications = excluded.email_notifications,
  new_orders = excluded.new_orders,
  order_status_change = excluded.order_status_change,
  order_cancellation = excluded.order_cancellation,
  low_stock = excluded.low_stock,
  out_of_stock = excluded.out_of_stock,
  stock_updates = excluded.stock_updates,
  new_payments = excluded.new_payments,
  invoice_reminders = excluded.invoice_reminders,
  daily_reports = excluded.daily_reports,
  system_updates = excluded.system_updates,
  security_alerts = excluded.security_alerts,
  marketing_emails = excluded.marketing_emails;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
src as (
  select
    o.external_order_no as order_id,
    o.channel,
    o.customer_name,
    o.total_amount
  from public.orders o
  join me on me.id = o.user_id
  where o.external_order_no in ('MP-2001', 'MP-2002')
)
insert into public.invoices (
  user_id,
  invoice_no,
  order_id,
  channel_name,
  customer_name,
  buyer_identity_number,
  buyer_identity_scheme,
  buyer_address,
  buyer_city,
  buyer_country,
  buyer_email,
  issued_at,
  total,
  tax_total,
  status,
  ettn,
  document_profile,
  invoice_type_code,
  currency_code,
  pdf_url
)
select
  me.id,
  case
    when s.order_id = 'MP-2001' then '-'
    else 'GIB2026000000001'
  end as invoice_no,
  s.order_id,
  s.channel,
  s.customer_name,
  case
    when s.order_id = 'MP-2001' then '10000000146'
    else '10000000214'
  end as buyer_identity_number,
  'TCKN' as buyer_identity_scheme,
  case
    when s.order_id = 'MP-2001' then 'Kozyatagi Mah. Defne Sok. No:18 D:7'
    else 'Bahcelievler Mah. 42. Sok. No:11 D:4'
  end as buyer_address,
  case
    when s.order_id = 'MP-2001' then 'Istanbul'
    else 'Ankara'
  end as buyer_city,
  'Turkiye' as buyer_country,
  case
    when s.order_id = 'MP-2001' then 'test.musteri@example.com'
    else 'test.musteri2@example.com'
  end as buyer_email,
  case
    when s.order_id = 'MP-2001' then now() - interval '3 hours'
    else now() - interval '1 day'
  end as issued_at,
  s.total_amount,
  round(s.total_amount / 6.0, 2) as tax_total,
  case
    when s.order_id = 'MP-2001' then 'pending'
    else 'issued'
  end as status,
  case
    when s.order_id = 'MP-2001' then '7fdf6a52-c7be-4ec7-bf79-6c1d146e6001'::uuid
    else '7fdf6a52-c7be-4ec7-bf79-6c1d146e6002'::uuid
  end as ettn,
  'EARSIVFATURA' as document_profile,
  'SATIS' as invoice_type_code,
  'TRY' as currency_code,
  case
    when s.order_id = 'MP-2001' then null
    else 'https://example.com/faturalar/' || s.order_id || '.pdf'
  end as pdf_url
from me
join src s on true
on conflict (user_id, order_id) do update
set
  invoice_no = excluded.invoice_no,
  channel_name = excluded.channel_name,
  customer_name = excluded.customer_name,
  buyer_identity_number = excluded.buyer_identity_number,
  buyer_identity_scheme = excluded.buyer_identity_scheme,
  buyer_address = excluded.buyer_address,
  buyer_city = excluded.buyer_city,
  buyer_country = excluded.buyer_country,
  buyer_email = excluded.buyer_email,
  issued_at = excluded.issued_at,
  total = excluded.total,
  tax_total = excluded.tax_total,
  status = excluded.status,
  ettn = excluded.ettn,
  document_profile = excluded.document_profile,
  invoice_type_code = excluded.invoice_type_code,
  currency_code = excluded.currency_code,
  pdf_url = excluded.pdf_url;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
src as (
  select
    o.external_order_no as order_id,
    o.channel as channel_name,
    o.customer_name,
    jsonb_array_length(o.items) as total_lines,
    coalesce(
      (
        select sum((item->>'quantity')::int)
        from jsonb_array_elements(o.items) as item
      ),
      0
    ) as total_quantity,
    case
      when o.status in ('new', 'preparing') then 'pending'
      else 'in_progress'
    end as status,
    case
      when o.external_order_no = 'MP-2001' then 'urgent'
      else 'high'
    end as priority,
    case
      when o.external_order_no = 'MP-2001' then 'Depo Kullanıcısı'
      else null
    end as assigned_to,
    case
      when o.external_order_no = 'MP-2001' then now() + interval '45 minutes'
      else now() + interval '90 minutes'
    end as due_at
  from public.orders o
  join me on me.id = o.user_id
  where o.external_order_no in ('MP-2001', 'MP-2002')
)
insert into public.picking_tasks (
  user_id,
  order_id,
  channel_name,
  customer_name,
  total_lines,
  total_quantity,
  status,
  priority,
  assigned_to,
  due_at
)
select
  me.id,
  s.order_id,
  s.channel_name,
  s.customer_name,
  s.total_lines,
  s.total_quantity,
  s.status,
  s.priority,
  s.assigned_to,
  s.due_at
from me
join src s on true
on conflict (user_id, order_id) do update
set
  channel_name = excluded.channel_name,
  customer_name = excluded.customer_name,
  total_lines = excluded.total_lines,
  total_quantity = excluded.total_quantity,
  status = excluded.status,
  priority = excluded.priority,
  assigned_to = excluded.assigned_to,
  due_at = excluded.due_at;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
task_src as (
  select
    pt.id as task_id,
    pt.user_id,
    o.items,
    pt.order_id
  from public.picking_tasks pt
  join public.orders o
    on o.user_id = pt.user_id
   and o.external_order_no = pt.order_id
  join me on me.id = pt.user_id
  where pt.order_id in ('MP-2001', 'MP-2002')
),
item_src as (
  select
    ts.task_id,
    ts.user_id,
    ts.order_id,
    elem.item,
    elem.ord::int as line_no
  from task_src ts,
  lateral jsonb_array_elements(ts.items) with ordinality as elem(item, ord)
)
insert into public.picking_items (
  id,
  task_id,
  user_id,
  product_name,
  sku,
  location,
  requested_qty,
  picked_qty,
  line_no
)
select
  gen_random_uuid(),
  i.task_id,
  i.user_id,
  coalesce(i.item->>'name', 'Demo Ürün'),
  coalesce(i.item->>'sku', 'SKU-NA'),
  'A-' || i.line_no || '-0' || i.line_no,
  coalesce((i.item->>'quantity')::int, 1),
  case
    when i.order_id = 'MP-2002' and i.line_no = 1
      then coalesce((i.item->>'quantity')::int, 1)
    else 0
  end,
  i.line_no
from item_src i
on conflict (user_id, task_id, sku, location) do update
set
  product_name = excluded.product_name,
  requested_qty = excluded.requested_qty,
  picked_qty = excluded.picked_qty,
  line_no = excluded.line_no;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
products_src as (
  select
    p.user_id,
    p.id::text as product_id
  from public.products p
  join me on me.id = p.user_id
  where p.sku in ('SKU-9001', 'SKU-9002')
),
movements as (
  select
    ps.user_id,
    ps.product_id,
    v.type,
    v.quantity,
    v.source,
    v.note,
    v.created_at
  from products_src ps
  cross join lateral (
    values
      ('inbound', 50, 'Satın alma - PO-1001', 'Tedarikçi girişi', now() - interval '5 days'),
      ('sale', -3, 'Sipariş MP-2001 · Trendyol', null, now() - interval '3 days'),
      ('sale', -2, 'Sipariş MP-2002 · Amazon', null, now() - interval '2 days'),
      ('return_inbound', 1, 'İade R-123', 'Hasarlı kutu, ürün sağlam.', now() - interval '1 day'),
      ('adjustment', -1, 'Stok sayım', '1 adet eksik bulundu.', now() - interval '10 hours')
  ) as v(type, quantity, source, note, created_at)
)
insert into public.stock_movements (
  user_id,
  product_id,
  type,
  quantity,
  source,
  note,
  created_at
)
select
  m.user_id,
  m.product_id,
  m.type,
  m.quantity,
  m.source,
  m.note,
  m.created_at
from movements m
where not exists (
  select 1
  from public.stock_movements sm
  where sm.user_id = m.user_id
    and sm.product_id = m.product_id
    and sm.type = m.type
    and sm.source = m.source
);

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.warehouses (
  user_id,
  code,
  name,
  warehouse_type,
  city,
  country,
  address,
  timezone,
  is_active,
  is_default,
  priority,
  metadata
)
select
  me.id,
  v.code,
  v.name,
  v.warehouse_type,
  v.city,
  'Türkiye',
  v.address,
  'Europe/Istanbul',
  true,
  v.is_default,
  v.priority,
  v.metadata
from me
cross join (
  values
    (
      'IST-ESN',
      'İstanbul Esenyurt Fulfillment',
      'fulfillment',
      'İstanbul',
      'Esenyurt OSB, 3. Cadde No:24',
      true,
      10,
      '{"serves":["Marmara","Ege"],"sameDay":true}'::jsonb
    ),
    (
      'ANK-CNK',
      'Ankara Çankaya Bölge Deposu',
      'fulfillment',
      'Ankara',
      'Çankaya Lojistik Merkezi, Blok B',
      false,
      20,
      '{"serves":["İç Anadolu","Karadeniz"],"sameDay":false}'::jsonb
    ),
    (
      'IST-IAD',
      'İstanbul İade ve Kalite Deposu',
      'returns',
      'İstanbul',
      'Hadımköy Geri Dönüş Alanı, Kapı 4',
      false,
      90,
      '{"returnsOnly":true}'::jsonb
    )
) as v(code, name, warehouse_type, city, address, is_default, priority, metadata)
on conflict (user_id, code) do update
set
  name = excluded.name,
  warehouse_type = excluded.warehouse_type,
  city = excluded.city,
  address = excluded.address,
  timezone = excluded.timezone,
  is_active = excluded.is_active,
  is_default = excluded.is_default,
  priority = excluded.priority,
  metadata = excluded.metadata;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, user_id, code
  from public.warehouses
  where user_id = (select id from me)
    and code in ('IST-ESN', 'ANK-CNK', 'IST-IAD')
),
bin_values as (
  select
    ws.user_id,
    ws.id as warehouse_id,
    v.code,
    v.name,
    v.zone,
    v.aisle,
    v.rack,
    v.shelf,
    v.position_code,
    v.is_pickable,
    v.is_receiving,
    v.picking_priority,
    v.metadata
  from warehouse_src ws
  join lateral (
    values
      (
        case
          when ws.code = 'IST-ESN' then 'IST-ESN-PICK-01'
          when ws.code = 'ANK-CNK' then 'ANK-CNK-PICK-01'
          else 'IST-IAD-RET-01'
        end,
        case
          when ws.code = 'IST-IAD' then 'İade Kabul'
          else 'Toplama Rafı'
        end,
        case
          when ws.code = 'IST-IAD' then 'RET'
          else 'PICK'
        end,
        'A',
        'R1',
        'S1',
        'P1',
        true,
        ws.code = 'IST-IAD',
        10,
        '{}'::jsonb
      ),
      (
        case
          when ws.code = 'IST-ESN' then 'IST-ESN-BULK-01'
          when ws.code = 'ANK-CNK' then 'ANK-CNK-BULK-01'
          else 'IST-IAD-QC-01'
        end,
        case
          when ws.code = 'IST-IAD' then 'Kalite Kontrol'
          else 'Ana Stok Alanı'
        end,
        case
          when ws.code = 'IST-IAD' then 'QC'
          else 'BULK'
        end,
        'B',
        'R2',
        'S2',
        'P1',
        ws.code <> 'IST-IAD',
        false,
        30,
        '{}'::jsonb
      )
  ) as v(code, name, zone, aisle, rack, shelf, position_code, is_pickable, is_receiving, picking_priority, metadata)
    on true
)
insert into public.warehouse_bins (
  user_id,
  warehouse_id,
  code,
  name,
  zone,
  aisle,
  rack,
  shelf,
  position_code,
  is_pickable,
  is_receiving,
  picking_priority,
  metadata
)
select
  user_id,
  warehouse_id,
  code,
  name,
  zone,
  aisle,
  rack,
  shelf,
  position_code,
  is_pickable,
  is_receiving,
  picking_priority,
  metadata
from bin_values
on conflict (user_id, warehouse_id, code) do update
set
  name = excluded.name,
  zone = excluded.zone,
  aisle = excluded.aisle,
  rack = excluded.rack,
  shelf = excluded.shelf,
  position_code = excluded.position_code,
  is_pickable = excluded.is_pickable,
  is_receiving = excluded.is_receiving,
  picking_priority = excluded.picking_priority,
  metadata = excluded.metadata;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
update public.products p
set
  barcode = case
    when p.sku = 'SKU-9001' then '8690000009001'
    when p.sku = 'SKU-9002' then '8690000009002'
    else p.barcode
  end,
  brand = case
    when p.sku = 'SKU-9001' then 'DemoTech'
    when p.sku = 'SKU-9002' then 'HomeBasic'
    else p.brand
  end,
  unit = 'adet'
where p.user_id = (select id from me)
  and p.sku in ('SKU-9001', 'SKU-9002');

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
products_src as (
  select user_id, id::text as product_id, sku
  from public.products
  where user_id = (select id from me)
    and sku in ('SKU-9001', 'SKU-9002')
),
bins_src as (
  select
    wb.user_id,
    wb.id as bin_id,
    wb.warehouse_id,
    w.code as warehouse_code,
    wb.code as bin_code
  from public.warehouse_bins wb
  join public.warehouses w on w.id = wb.warehouse_id
  where wb.user_id = (select id from me)
),
balance_values as (
  select
    ps.user_id,
    ps.product_id,
    ps.sku,
    bs.warehouse_id,
    bs.bin_id,
    v.on_hand,
    v.reserved,
    v.inbound,
    v.outbound,
    v.damaged,
    v.safety_stock,
    v.reorder_point,
    v.reorder_qty,
    v.metadata
  from products_src ps
  join lateral (
    values
      (
        case when ps.sku = 'SKU-9001' then 'IST-ESN' else 'ANK-CNK' end,
        case when ps.sku = 'SKU-9001' then 'IST-ESN-PICK-01' else 'ANK-CNK-PICK-01' end,
        case when ps.sku = 'SKU-9001' then 7 else 3 end,
        case when ps.sku = 'SKU-9001' then 2 else 1 end,
        0,
        0,
        0,
        case when ps.sku = 'SKU-9001' then 2 else 1 end,
        case when ps.sku = 'SKU-9001' then 6 else 3 end,
        case when ps.sku = 'SKU-9001' then 12 else 6 end,
        '{"role":"pick-face"}'::jsonb
      ),
      (
        case when ps.sku = 'SKU-9001' then 'ANK-CNK' else 'IST-ESN' end,
        case when ps.sku = 'SKU-9001' then 'ANK-CNK-BULK-01' else 'IST-ESN-BULK-01' end,
        case when ps.sku = 'SKU-9001' then 10 else 5 end,
        0,
        case when ps.sku = 'SKU-9002' then 6 else 0 end,
        0,
        0,
        case when ps.sku = 'SKU-9001' then 4 else 2 end,
        case when ps.sku = 'SKU-9001' then 8 else 4 end,
        case when ps.sku = 'SKU-9001' then 16 else 8 end,
        '{"role":"bulk"}'::jsonb
      ),
      (
        'IST-ESN',
        'IST-ESN-BULK-01',
        case when ps.sku = 'SKU-9001' then 8 else 0 end,
        0,
        0,
        0,
        0,
        case when ps.sku = 'SKU-9001' then 4 else 0 end,
        case when ps.sku = 'SKU-9001' then 8 else 0 end,
        case when ps.sku = 'SKU-9001' then 16 else 0 end,
        '{"role":"buffer"}'::jsonb
      )
  ) as v(warehouse_code, bin_code, on_hand, reserved, inbound, outbound, damaged, safety_stock, reorder_point, reorder_qty, metadata)
    on true
  join bins_src bs
    on bs.user_id = ps.user_id
   and bs.warehouse_code = v.warehouse_code
   and bs.bin_code = v.bin_code
  where v.on_hand > 0 or v.inbound > 0 or v.reserved > 0
)
insert into public.inventory_balances (
  user_id,
  warehouse_id,
  bin_id,
  product_id,
  sku,
  on_hand,
  reserved,
  inbound,
  outbound,
  damaged,
  safety_stock,
  reorder_point,
  reorder_qty,
  last_counted_at,
  metadata
)
select
  user_id,
  warehouse_id,
  bin_id,
  product_id,
  sku,
  on_hand,
  reserved,
  inbound,
  outbound,
  damaged,
  safety_stock,
  reorder_point,
  reorder_qty,
  now() - interval '1 day',
  metadata
from balance_values
on conflict (user_id, warehouse_id, bin_id, product_id) do update
set
  sku = excluded.sku,
  on_hand = excluded.on_hand,
  reserved = excluded.reserved,
  inbound = excluded.inbound,
  outbound = excluded.outbound,
  damaged = excluded.damaged,
  safety_stock = excluded.safety_stock,
  reorder_point = excluded.reorder_point,
  reorder_qty = excluded.reorder_qty,
  last_counted_at = excluded.last_counted_at,
  metadata = excluded.metadata;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
),
bin_src as (
  select wb.id, wb.code, w.code as warehouse_code
  from public.warehouse_bins wb
  join public.warehouses w on w.id = wb.warehouse_id
  where wb.user_id = (select id from me)
),
product_src as (
  select id::text as product_id, sku
  from public.products
  where user_id = (select id from me)
),
reservation_values as (
  select
    (select id from me) as user_id,
    'MP-2001' as order_id,
    'MP-2001' as order_no,
    w.id as warehouse_id,
    b.id as bin_id,
    p.product_id,
    p.sku,
    2 as quantity,
    'active' as status,
    now() + interval '8 hours' as expires_at,
    'Sipariş tahsisi' as note
  from warehouse_src w
  join bin_src b
    on b.warehouse_code = w.code
   and b.code = 'IST-ESN-PICK-01'
  join product_src p
    on p.sku = 'SKU-9001'
  where w.code = 'IST-ESN'
)
insert into public.stock_reservations (
  user_id,
  order_id,
  order_no,
  warehouse_id,
  bin_id,
  product_id,
  sku,
  quantity,
  status,
  expires_at,
  note
)
select
  user_id,
  order_id,
  order_no,
  warehouse_id,
  bin_id,
  product_id,
  sku,
  quantity,
  status,
  expires_at,
  note
from reservation_values rv
where not exists (
  select 1
  from public.stock_reservations sr
  where sr.user_id = rv.user_id
    and sr.order_id = rv.order_id
    and sr.product_id = rv.product_id
    and sr.warehouse_id = rv.warehouse_id
    and sr.status = rv.status
);

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
w as (
  select code, id
  from public.warehouses
  where user_id = (select id from me)
),
src as (
  select
    (select id from me) as user_id,
    'TRF-2026-0001' as transfer_no,
    (select id from w where code = 'IST-ESN') as source_warehouse_id,
    (select id from w where code = 'ANK-CNK') as destination_warehouse_id,
    'shipped' as status,
    now() - interval '4 hours' as requested_at,
    now() + interval '20 hours' as expected_at,
    now() - interval '2 hours' as shipped_at,
    'Marmara stok fazlası Ankara bölgesine aktarılıyor.' as note
)
insert into public.transfer_orders (
  user_id,
  transfer_no,
  source_warehouse_id,
  destination_warehouse_id,
  status,
  requested_at,
  expected_at,
  shipped_at,
  note
)
select
  user_id,
  transfer_no,
  source_warehouse_id,
  destination_warehouse_id,
  status,
  requested_at,
  expected_at,
  shipped_at,
  note
from src
where source_warehouse_id is not null and destination_warehouse_id is not null
on conflict (user_id, transfer_no) do update
set
  source_warehouse_id = excluded.source_warehouse_id,
  destination_warehouse_id = excluded.destination_warehouse_id,
  status = excluded.status,
  requested_at = excluded.requested_at,
  expected_at = excluded.expected_at,
  shipped_at = excluded.shipped_at,
  note = excluded.note;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
transfer_src as (
  select id
  from public.transfer_orders
  where user_id = (select id from me)
    and transfer_no = 'TRF-2026-0001'
),
bin_src as (
  select
    wb.id,
    wb.code
  from public.warehouse_bins wb
  where wb.user_id = (select id from me)
),
product_src as (
  select id::text as product_id, sku, name
  from public.products
  where user_id = (select id from me)
    and sku = 'SKU-9001'
)
insert into public.transfer_items (
  user_id,
  transfer_order_id,
  product_id,
  sku,
  product_name,
  source_bin_id,
  destination_bin_id,
  requested_qty,
  picked_qty,
  shipped_qty,
  received_qty,
  line_no
)
select
  (select id from me),
  t.id,
  p.product_id,
  p.sku,
  p.name,
  (select id from bin_src where code = 'IST-ESN-BULK-01'),
  (select id from bin_src where code = 'ANK-CNK-BULK-01'),
  5,
  5,
  5,
  0,
  1
from transfer_src t
cross join product_src p
on conflict (user_id, transfer_order_id, line_no) do update
set
  product_id = excluded.product_id,
  sku = excluded.sku,
  product_name = excluded.product_name,
  source_bin_id = excluded.source_bin_id,
  destination_bin_id = excluded.destination_bin_id,
  requested_qty = excluded.requested_qty,
  picked_qty = excluded.picked_qty,
  shipped_qty = excluded.shipped_qty,
  received_qty = excluded.received_qty;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
)
insert into public.suppliers (
  user_id,
  code,
  name,
  contact_name,
  email,
  phone,
  tax_number,
  city,
  country,
  address,
  lead_time_days,
  currency_code,
  is_active,
  metadata
)
select
  me.id,
  'TED-0001',
  'Demo Tedarik ve Lojistik A.Ş.',
  'Ayşe Yılmaz',
  'satinalma@demotedarik.com',
  '+90 312 555 11 22',
  '1234567890',
  'Ankara',
  'Türkiye',
  'Ostim OSB 1200. Cadde No:18',
  5,
  'TRY',
  true,
  '{"categoryFocus":["Elektronik","Ev"]}'::jsonb
from me
on conflict (user_id, code) do update
set
  name = excluded.name,
  contact_name = excluded.contact_name,
  email = excluded.email,
  phone = excluded.phone,
  tax_number = excluded.tax_number,
  city = excluded.city,
  country = excluded.country,
  address = excluded.address,
  lead_time_days = excluded.lead_time_days,
  currency_code = excluded.currency_code,
  is_active = excluded.is_active,
  metadata = excluded.metadata;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
supplier_src as (
  select id
  from public.suppliers
  where user_id = (select id from me)
    and code = 'TED-0001'
),
warehouse_src as (
  select id
  from public.warehouses
  where user_id = (select id from me)
    and code = 'ANK-CNK'
)
insert into public.purchase_orders (
  user_id,
  po_no,
  supplier_id,
  warehouse_id,
  status,
  ordered_at,
  eta_at,
  currency_code,
  subtotal,
  tax_total,
  total,
  note
)
select
  me.id,
  'PO-2026-0001',
  s.id,
  w.id,
  'approved',
  now() - interval '1 day',
  now() + interval '4 days',
  'TRY',
  1200.00,
  240.00,
  1440.00,
  'Ankara bölge deposu için replenishment siparişi.'
from me
join supplier_src s on true
join warehouse_src w on true
on conflict (user_id, po_no) do update
set
  supplier_id = excluded.supplier_id,
  warehouse_id = excluded.warehouse_id,
  status = excluded.status,
  ordered_at = excluded.ordered_at,
  eta_at = excluded.eta_at,
  currency_code = excluded.currency_code,
  subtotal = excluded.subtotal,
  tax_total = excluded.tax_total,
  total = excluded.total,
  note = excluded.note;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
po_src as (
  select id
  from public.purchase_orders
  where user_id = (select id from me)
    and po_no = 'PO-2026-0001'
),
product_src as (
  select id::text as product_id, sku, name
  from public.products
  where user_id = (select id from me)
    and sku = 'SKU-9002'
)
insert into public.purchase_order_items (
  user_id,
  purchase_order_id,
  product_id,
  sku,
  product_name,
  ordered_qty,
  received_qty,
  unit_cost,
  tax_rate,
  line_no
)
select
  (select id from me),
  po.id,
  p.product_id,
  p.sku,
  p.name,
  12,
  0,
  100.00,
  20.00,
  1
from po_src po
cross join product_src p
on conflict (user_id, purchase_order_id, line_no) do update
set
  product_id = excluded.product_id,
  sku = excluded.sku,
  product_name = excluded.product_name,
  ordered_qty = excluded.ordered_qty,
  received_qty = excluded.received_qty,
  unit_cost = excluded.unit_cost,
  tax_rate = excluded.tax_rate;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
supplier_src as (
  select id
  from public.suppliers
  where user_id = (select id from me)
    and code = 'TED-0001'
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
    and code in ('IST-ESN', 'ANK-CNK')
),
product_src as (
  select id::text as product_id, sku
  from public.products
  where user_id = (select id from me)
    and sku in ('SKU-9001', 'SKU-9002')
),
rule_values as (
  select
    me.id as user_id,
    p.product_id,
    w.id as warehouse_id,
    s.id as supplier_id,
    case
      when p.sku = 'SKU-9001' and w.code = 'IST-ESN' then 8
      when p.sku = 'SKU-9001' then 6
      when w.code = 'ANK-CNK' then 4
      else 2
    end as min_qty,
    case
      when p.sku = 'SKU-9001' and w.code = 'IST-ESN' then 20
      when p.sku = 'SKU-9001' then 16
      when w.code = 'ANK-CNK' then 10
      else 6
    end as target_qty,
    case
      when p.sku = 'SKU-9001' then 12
      else 8
    end as reorder_qty,
    5 as lead_time_days
  from me
  join supplier_src s on true
  join warehouse_src w on true
  join product_src p on true
)
insert into public.inventory_reorder_rules (
  user_id,
  product_id,
  warehouse_id,
  supplier_id,
  min_qty,
  target_qty,
  reorder_qty,
  lead_time_days,
  is_active
)
select
  user_id,
  product_id,
  warehouse_id,
  supplier_id,
  min_qty,
  target_qty,
  reorder_qty,
  lead_time_days,
  true
from rule_values
on conflict (user_id, product_id, warehouse_id) do update
set
  supplier_id = excluded.supplier_id,
  min_qty = excluded.min_qty,
  target_qty = excluded.target_qty,
  reorder_qty = excluded.reorder_qty,
  lead_time_days = excluded.lead_time_days,
  is_active = excluded.is_active;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id
  from public.warehouses
  where user_id = (select id from me)
    and code = 'IST-ESN'
),
bin_src as (
  select id
  from public.warehouse_bins
  where user_id = (select id from me)
    and code = 'IST-ESN-PICK-01'
)
insert into public.cycle_counts (
  user_id,
  count_no,
  warehouse_id,
  bin_id,
  status,
  scheduled_at,
  counted_at,
  reconciled_at,
  counted_by,
  note
)
select
  me.id,
  'CC-2026-0001',
  w.id,
  b.id,
  'reconciled',
  now() - interval '2 days',
  now() - interval '2 days' + interval '30 minutes',
  now() - interval '2 days' + interval '1 hour',
  'Depo Kullanıcısı',
  'Pick-face doğrulama sayımı'
from me
join warehouse_src w on true
join bin_src b on true
on conflict (user_id, count_no) do update
set
  warehouse_id = excluded.warehouse_id,
  bin_id = excluded.bin_id,
  status = excluded.status,
  scheduled_at = excluded.scheduled_at,
  counted_at = excluded.counted_at,
  reconciled_at = excluded.reconciled_at,
  counted_by = excluded.counted_by,
  note = excluded.note;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
count_src as (
  select id
  from public.cycle_counts
  where user_id = (select id from me)
    and count_no = 'CC-2026-0001'
),
product_src as (
  select id::text as product_id, sku, name
  from public.products
  where user_id = (select id from me)
    and sku = 'SKU-9001'
)
insert into public.cycle_count_items (
  user_id,
  cycle_count_id,
  product_id,
  sku,
  product_name,
  expected_qty,
  counted_qty,
  line_no,
  note
)
select
  (select id from me),
  c.id,
  p.product_id,
  p.sku,
  p.name,
  7,
  7,
  1,
  'Fark bulunmadı'
from count_src c
cross join product_src p
on conflict (user_id, cycle_count_id, line_no) do update
set
  product_id = excluded.product_id,
  sku = excluded.sku,
  product_name = excluded.product_name,
  expected_qty = excluded.expected_qty,
  counted_qty = excluded.counted_qty,
  note = excluded.note;

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
),
bin_src as (
  select wb.id, wb.code, w.code as warehouse_code
  from public.warehouse_bins wb
  join public.warehouses w on w.id = wb.warehouse_id
  where wb.user_id = (select id from me)
),
product_src as (
  select id::text as product_id, sku
  from public.products
  where user_id = (select id from me)
)
update public.orders o
set fulfillment_warehouse_id = case
  when o.external_order_no = 'MP-2001' then (select id from warehouse_src where code = 'IST-ESN')
  when o.external_order_no = 'MP-2002' then (select id from warehouse_src where code = 'ANK-CNK')
  else o.fulfillment_warehouse_id
end
where o.user_id = (select id from me)
  and o.external_order_no in ('MP-2001', 'MP-2002');

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
)
update public.shipments s
set warehouse_id = case
  when s.order_no = 'MP-2001' then (select id from warehouse_src where code = 'IST-ESN')
  when s.order_no = 'MP-2002' then (select id from warehouse_src where code = 'ANK-CNK')
  else s.warehouse_id
end
where s.user_id = (select id from me)
  and s.order_no in ('MP-2001', 'MP-2002');

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
)
update public.picking_tasks pt
set warehouse_id = case
  when pt.order_id = 'MP-2001' then (select id from warehouse_src where code = 'IST-ESN')
  when pt.order_id = 'MP-2002' then (select id from warehouse_src where code = 'ANK-CNK')
  else pt.warehouse_id
end
where pt.user_id = (select id from me)
  and pt.order_id in ('MP-2001', 'MP-2002');

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
bin_src as (
  select wb.id, wb.code
  from public.warehouse_bins wb
  where wb.user_id = (select id from me)
)
update public.picking_items pi
set bin_id = case
  when pi.task_id in (
    select id from public.picking_tasks
    where user_id = (select id from me) and order_id = 'MP-2001'
  ) then (select id from bin_src where code = 'IST-ESN-PICK-01')
  when pi.task_id in (
    select id from public.picking_tasks
    where user_id = (select id from me) and order_id = 'MP-2002'
  ) then (select id from bin_src where code = 'ANK-CNK-PICK-01')
  else pi.bin_id
end
where pi.user_id = (select id from me);

with me as (
  select id
  from auth.users
  order by created_at asc
  limit 1
),
warehouse_src as (
  select id, code
  from public.warehouses
  where user_id = (select id from me)
),
bin_src as (
  select wb.id, wb.code, w.code as warehouse_code
  from public.warehouse_bins wb
  join public.warehouses w on w.id = wb.warehouse_id
  where wb.user_id = (select id from me)
)
update public.stock_movements sm
set
  warehouse_id = case
    when sm.source like 'Sipariş MP-2002%' then (select id from warehouse_src where code = 'ANK-CNK')
    else (select id from warehouse_src where code = 'IST-ESN')
  end,
  bin_id = case
    when sm.source like 'Sipariş MP-2002%' then (select id from bin_src where code = 'ANK-CNK-PICK-01')
    when sm.source like 'Sipariş MP-2001%' then (select id from bin_src where code = 'IST-ESN-PICK-01')
    else (select id from bin_src where code = 'IST-ESN-BULK-01')
  end,
  reference_type = case
    when sm.type = 'sale' then 'order'
    when sm.type = 'return_inbound' then 'return'
    when sm.type = 'adjustment' then 'cycle_count'
    else 'purchase_order'
  end,
  reference_id = case
    when sm.source like 'Sipariş MP-2001%' then 'MP-2001'
    when sm.source like 'Sipariş MP-2002%' then 'MP-2002'
    when sm.source like 'Satın alma%' then 'PO-1001'
    when sm.source like 'İade%' then 'R-123'
    else 'COUNT-0001'
  end
where sm.user_id = (select id from me);
