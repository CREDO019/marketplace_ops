-- Showcase veri seti:
-- 1) founder_email alanini kurucu hesabinla degistir.
-- 2) release_showcase_accounts.sql sonrasinda calistir.
-- 3) Siparis, urun, depo, kargo, fatura, toplama ve stok sayim ekranlarini doldurur.

do $$
begin
  if not exists (
    select 1
    from auth.users
    where lower(email) = lower('emirhansarta@gmail.com')
  ) then
    raise exception
      'seed_showcase.sql icindeki founder_email alanini kendi kurucu e-postanla degistir.';
  end if;
end $$;

alter table public.products
  add column if not exists barcode text;

with config as (
  select
    'emirhansarta@gmail.com'::text as founder_email,
    'Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.'::text as company_name,
    '3456789012'::text as tax_number,
    'Maslak'::text as tax_office,
    'Maslak Mah. Buyukdere Cad. No:237 Kat:11 Sariyer/Istanbul'::text as address,
    'Istanbul'::text as city,
    'Turkiye'::text as country
),
founder as (
  select
    u.id as user_id,
    coalesce(p.tenant_id, cs.tenant_id, 1) as tenant_id,
    c.company_name,
    c.tax_number,
    c.tax_office,
    c.address,
    c.city,
    c.country
  from config c
  join auth.users u on lower(u.email) = lower(c.founder_email)
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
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
  f.user_id,
  f.tenant_id,
  f.company_name,
  f.tax_number,
  f.tax_office,
  f.address,
  f.city,
  f.country,
  'e_invoice_and_archive',
  'Kolaysoft',
  true
from founder f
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

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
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
  f.user_id,
  c.name,
  'marketplace',
  c.status,
  c.is_active,
  c.last_sync_at
from founder f
cross join (
  values
    ('Trendyol', 'connected', true, now() - interval '4 minutes'),
    ('Hepsiburada', 'connected', true, now() - interval '11 minutes'),
    ('Amazon TR', 'connected', true, now() - interval '17 minutes'),
    ('CicekSepeti', 'error', true, now() - interval '42 minutes')
) as c(name, status, is_active, last_sync_at)
on conflict (user_id, name) do update
set
  type = excluded.type,
  status = excluded.status,
  is_active = excluded.is_active,
  last_sync_at = excluded.last_sync_at;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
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
  priority
)
select
  f.user_id,
  w.code,
  w.name,
  w.warehouse_type,
  w.city,
  w.country,
  w.address,
  'Europe/Istanbul',
  true,
  w.is_default,
  w.priority
from founder f
cross join (
  values
    (
      'IST-ESN',
      'Istanbul Esenyurt Fulfillment Center',
      'fulfillment',
      'Istanbul',
      'Turkiye',
      'Zafer Mah. 110. Sok. No:12 Esenyurt / Istanbul',
      true,
      10
    ),
    (
      'ANK-ETI',
      'Ankara Etimesgut Returns Hub',
      'returns',
      'Ankara',
      'Turkiye',
      'Ahi Mesut Mah. 2016. Cad. No:8 Etimesgut / Ankara',
      false,
      20
    )
) as w(code, name, warehouse_type, city, country, address, is_default, priority)
on conflict (user_id, code) do update
set
  name = excluded.name,
  warehouse_type = excluded.warehouse_type,
  city = excluded.city,
  country = excluded.country,
  address = excluded.address,
  timezone = excluded.timezone,
  is_active = excluded.is_active,
  is_default = excluded.is_default,
  priority = excluded.priority;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
warehouse_src as (
  select id, code, user_id
  from public.warehouses
  where user_id = (select user_id from founder)
    and code in ('IST-ESN', 'ANK-ETI')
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
  is_active,
  is_pickable,
  is_receiving,
  picking_priority
)
select
  ws.user_id,
  ws.id,
  b.code,
  b.name,
  b.zone,
  b.aisle,
  b.rack,
  b.shelf,
  b.position_code,
  true,
  b.is_pickable,
  b.is_receiving,
  b.picking_priority
from warehouse_src ws
join (
  values
    (
      'IST-ESN',
      'IST-ESN-PICK-01',
      'Fast Picking Lane',
      'PICK',
      'A1',
      'R1',
      'S1',
      'P1',
      true,
      false,
      10
    ),
    (
      'IST-ESN',
      'IST-ESN-BULK-01',
      'Main Bulk Reserve',
      'BULK',
      'A2',
      'R4',
      'S2',
      'P8',
      true,
      false,
      40
    ),
    (
      'ANK-ETI',
      'ANK-ETI-RET-01',
      'Returns Inspection Area',
      'RET',
      'B1',
      'R2',
      'S1',
      'P2',
      false,
      true,
      30
    ),
    (
      'ANK-ETI',
      'ANK-ETI-BULK-01',
      'Returns Reserve Rack',
      'BULK',
      'B3',
      'R6',
      'S4',
      'P9',
      true,
      false,
      60
    )
) as b(
  warehouse_code,
  code,
  name,
  zone,
  aisle,
  rack,
  shelf,
  position_code,
  is_pickable,
  is_receiving,
  picking_priority
) on b.warehouse_code = ws.code
on conflict (user_id, warehouse_id, code) do update
set
  name = excluded.name,
  zone = excluded.zone,
  aisle = excluded.aisle,
  rack = excluded.rack,
  shelf = excluded.shelf,
  position_code = excluded.position_code,
  is_active = excluded.is_active,
  is_pickable = excluded.is_pickable,
  is_receiving = excluded.is_receiving,
  picking_priority = excluded.picking_priority;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
)
insert into public.products (
  user_id,
  sku,
  barcode,
  name,
  category,
  total_stock,
  base_price,
  channel_stocks
)
select
  f.user_id,
  p.sku,
  p.barcode,
  p.name,
  p.category,
  p.total_stock,
  p.base_price,
  p.channel_stocks
from founder f
cross join (
  values
    (
      'SKU-ATLAS-COF-350',
      '8690000003501',
      'Atlas Brew Stainless Tumbler 350ml',
      'Mutfak',
      36,
      649.90,
      jsonb_build_array(
        jsonb_build_object('channelName', 'Trendyol', 'isActive', true, 'stock', 18, 'price', 659.90),
        jsonb_build_object('channelName', 'Hepsiburada', 'isActive', true, 'stock', 10, 'price', 649.90),
        jsonb_build_object('channelName', 'Amazon TR', 'isActive', true, 'stock', 8, 'price', 669.90)
      )
    ),
    (
      'SKU-ATLAS-DSK-15',
      '8690000015018',
      'Northline Aluminium Laptop Stand',
      'Ofis',
      12,
      899.00,
      jsonb_build_array(
        jsonb_build_object('channelName', 'Trendyol', 'isActive', true, 'stock', 4, 'price', 919.00),
        jsonb_build_object('channelName', 'Hepsiburada', 'isActive', true, 'stock', 4, 'price', 899.00),
        jsonb_build_object('channelName', 'Amazon TR', 'isActive', true, 'stock', 4, 'price', 929.00)
      )
    ),
    (
      'SKU-ATLAS-CBL-2M',
      '8690000020005',
      'Pulse USB-C 100W Cable 2m',
      'Aksesuar',
      64,
      249.90,
      jsonb_build_array(
        jsonb_build_object('channelName', 'Trendyol', 'isActive', true, 'stock', 24, 'price', 259.90),
        jsonb_build_object('channelName', 'Hepsiburada', 'isActive', true, 'stock', 16, 'price', 249.90),
        jsonb_build_object('channelName', 'Amazon TR', 'isActive', true, 'stock', 24, 'price', 269.90)
      )
    )
) as p(sku, barcode, name, category, total_stock, base_price, channel_stocks)
on conflict (user_id, sku) do update
set
  barcode = excluded.barcode,
  name = excluded.name,
  category = excluded.category,
  total_stock = excluded.total_stock,
  base_price = excluded.base_price,
  channel_stocks = excluded.channel_stocks;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
product_src as (
  select id::text as product_id, sku, user_id
  from public.products
  where user_id = (select user_id from founder)
),
bin_src as (
  select wb.id as bin_id, wb.user_id, wb.code as bin_code, w.id as warehouse_id
  from public.warehouse_bins wb
  join public.warehouses w on w.id = wb.warehouse_id
  where wb.user_id = (select user_id from founder)
),
stock_rows as (
  values
    ('SKU-ATLAS-COF-350', 'IST-ESN-PICK-01', 6, 1, 0, 0, 0, 2, 8, 16),
    ('SKU-ATLAS-COF-350', 'IST-ESN-BULK-01', 14, 0, 0, 0, 0, 4, 10, 20),
    ('SKU-ATLAS-COF-350', 'ANK-ETI-BULK-01', 16, 0, 0, 0, 0, 4, 10, 20),
    ('SKU-ATLAS-DSK-15', 'IST-ESN-PICK-01', 1, 0, 0, 0, 0, 1, 4, 8),
    ('SKU-ATLAS-DSK-15', 'IST-ESN-BULK-01', 3, 0, 0, 0, 0, 2, 6, 10),
    ('SKU-ATLAS-DSK-15', 'ANK-ETI-BULK-01', 8, 0, 0, 0, 0, 2, 6, 10),
    ('SKU-ATLAS-CBL-2M', 'IST-ESN-PICK-01', 12, 2, 0, 0, 0, 4, 16, 24),
    ('SKU-ATLAS-CBL-2M', 'IST-ESN-BULK-01', 28, 0, 0, 0, 0, 8, 20, 32),
    ('SKU-ATLAS-CBL-2M', 'ANK-ETI-BULK-01', 24, 0, 0, 0, 0, 6, 18, 24)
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
  last_counted_at
)
select
  ps.user_id,
  bs.warehouse_id,
  bs.bin_id,
  ps.product_id,
  ps.sku,
  sr.column3,
  sr.column4,
  sr.column5,
  sr.column6,
  sr.column7,
  sr.column8,
  sr.column9,
  sr.column10,
  now() - interval '1 day'
from stock_rows sr
join product_src ps on ps.sku = sr.column1
join bin_src bs on bs.bin_code = sr.column2 and bs.user_id = ps.user_id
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
  last_counted_at = excluded.last_counted_at;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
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
  f.user_id,
  o.order_no,
  o.channel,
  o.customer_name,
  o.total_amount,
  o.status,
  o.items
from founder f
cross join (
  values
    (
      'ATL-ORD-260312-001',
      'Trendyol',
      'Ayse Kara',
      899.80,
      'preparing',
      jsonb_build_array(
        jsonb_build_object('id', 1, 'sku', 'SKU-ATLAS-COF-350', 'name', 'Atlas Brew Stainless Tumbler 350ml', 'quantity', 1, 'price', 649.90),
        jsonb_build_object('id', 2, 'sku', 'SKU-ATLAS-CBL-2M', 'name', 'Pulse USB-C 100W Cable 2m', 'quantity', 1, 'price', 249.90)
      )
    ),
    (
      'ATL-ORD-260312-002',
      'Hepsiburada',
      'Murat Demir',
      899.00,
      'shipped',
      jsonb_build_array(
        jsonb_build_object('id', 1, 'sku', 'SKU-ATLAS-DSK-15', 'name', 'Northline Aluminium Laptop Stand', 'quantity', 1, 'price', 899.00)
      )
    ),
    (
      'ATL-ORD-260312-003',
      'Amazon TR',
      'Selin Yildiz',
      499.80,
      'new',
      jsonb_build_array(
        jsonb_build_object('id', 1, 'sku', 'SKU-ATLAS-CBL-2M', 'name', 'Pulse USB-C 100W Cable 2m', 'quantity', 2, 'price', 249.90)
      )
    )
) as o(order_no, channel, customer_name, total_amount, status, items)
on conflict (user_id, external_order_no) do update
set
  channel = excluded.channel,
  customer_name = excluded.customer_name,
  total_amount = excluded.total_amount,
  status = excluded.status,
  items = excluded.items;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
order_src as (
  select user_id, external_order_no, customer_name
  from public.orders
  where user_id = (select user_id from founder)
    and external_order_no in (
      'ATL-ORD-260312-001',
      'ATL-ORD-260312-002',
      'ATL-ORD-260312-003'
    )
)
insert into public.shipments (
  user_id,
  order_id,
  order_no,
  carrier,
  tracking_number,
  status,
  shipped_at,
  delivered_at,
  label_url,
  customer_name,
  customer_address,
  weight,
  desi,
  metadata
)
select
  os.user_id,
  os.external_order_no,
  os.external_order_no,
  s.carrier,
  s.tracking_number,
  s.status,
  s.shipped_at,
  s.delivered_at,
  s.label_url,
  os.customer_name,
  s.customer_address,
  s.weight,
  s.desi,
  jsonb_build_object('serviceLevel', s.service_level)
from order_src os
join (
  values
    (
      'ATL-ORD-260312-001',
      'Yurtici Kargo',
      'YK260312001',
      'label_created',
      now() - interval '35 minutes',
      null::timestamptz,
      'https://files.example.com/labels/ATL-ORD-260312-001.pdf',
      'Atasehir Mah. 316. Sok. No:21 D:9 Istanbul',
      1.20,
      '2',
      'standart'
    ),
    (
      'ATL-ORD-260312-002',
      'MNG Kargo',
      'MNG260312002',
      'delivered',
      now() - interval '1 day',
      now() - interval '16 hours',
      'https://files.example.com/labels/ATL-ORD-260312-002.pdf',
      'Bahcelievler Mah. 42. Sok. No:11 D:4 Ankara',
      2.10,
      '3',
      'teslim edildi'
    )
) as s(
  order_no,
  carrier,
  tracking_number,
  status,
  shipped_at,
  delivered_at,
  label_url,
  customer_address,
  weight,
  desi,
  service_level
) on s.order_no = os.external_order_no
on conflict (user_id, order_id) do update
set
  order_no = excluded.order_no,
  carrier = excluded.carrier,
  tracking_number = excluded.tracking_number,
  status = excluded.status,
  shipped_at = excluded.shipped_at,
  delivered_at = excluded.delivered_at,
  label_url = excluded.label_url,
  customer_name = excluded.customer_name,
  customer_address = excluded.customer_address,
  weight = excluded.weight,
  desi = excluded.desi,
  metadata = excluded.metadata;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
order_src as (
  select user_id, external_order_no, channel, customer_name, total_amount
  from public.orders
  where user_id = (select user_id from founder)
    and external_order_no in (
      'ATL-ORD-260312-001',
      'ATL-ORD-260312-002',
      'ATL-ORD-260312-003'
    )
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
  os.user_id,
  i.invoice_no,
  os.external_order_no,
  os.channel,
  os.customer_name,
  i.buyer_identity_number,
  i.buyer_identity_scheme,
  i.buyer_address,
  i.buyer_city,
  'Turkiye',
  i.buyer_email,
  i.issued_at,
  os.total_amount,
  round(os.total_amount / 6.0, 2),
  i.status,
  i.ettn,
  'EARSIVFATURA',
  'SATIS',
  'TRY',
  i.pdf_url
from order_src os
join (
  values
    (
      'ATL-ORD-260312-001',
      '-',
      '10000000146',
      'TCKN',
      'Atasehir Mah. 316. Sok. No:21 D:9',
      'Istanbul',
      'ayse.kara@example.com',
      now() - interval '25 minutes',
      'pending',
      '5e0c18d2-6f14-4dc0-8de7-7f6a0ce1b001'::uuid,
      null::text
    ),
    (
      'ATL-ORD-260312-002',
      'GIB2026000000042',
      '10000000214',
      'TCKN',
      'Bahcelievler Mah. 42. Sok. No:11 D:4',
      'Ankara',
      'murat.demir@example.com',
      now() - interval '1 day',
      'issued',
      '5e0c18d2-6f14-4dc0-8de7-7f6a0ce1b002'::uuid,
      'https://files.example.com/invoices/ATL-ORD-260312-002.pdf'
    ),
    (
      'ATL-ORD-260312-003',
      '-',
      '10000000382',
      'TCKN',
      'Adnan Kahveci Mah. 1. Cinar Sok. No:3 D:6',
      'Istanbul',
      'selin.yildiz@example.com',
      now() - interval '10 minutes',
      'pending',
      '5e0c18d2-6f14-4dc0-8de7-7f6a0ce1b003'::uuid,
      null::text
    )
) as i(
  order_no,
  invoice_no,
  buyer_identity_number,
  buyer_identity_scheme,
  buyer_address,
  buyer_city,
  buyer_email,
  issued_at,
  status,
  ettn,
  pdf_url
) on i.order_no = os.external_order_no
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

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
task_rows as (
  values
    (
      'ATL-ORD-260312-001',
      'Trendyol',
      'Ayse Kara',
      2,
      2,
      'in_progress',
      'urgent',
      'Warehouse Operator',
      now() + interval '25 minutes'
    ),
    (
      'ATL-ORD-260312-003',
      'Amazon TR',
      'Selin Yildiz',
      1,
      2,
      'pending',
      'high',
      'Warehouse Operator',
      now() + interval '55 minutes'
    )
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
  f.user_id,
  tr.column1,
  tr.column2,
  tr.column3,
  tr.column4,
  tr.column5,
  tr.column6,
  tr.column7,
  tr.column8,
  tr.column9
from founder f
cross join task_rows tr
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

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
task_src as (
  select id as task_id, user_id, order_id
  from public.picking_tasks
  where user_id = (select user_id from founder)
    and order_id in ('ATL-ORD-260312-001', 'ATL-ORD-260312-003')
),
item_rows as (
  values
    ('ATL-ORD-260312-001', 'Atlas Brew Stainless Tumbler 350ml', 'SKU-ATLAS-COF-350', 'IST-ESN-PICK-01', 1, 0, 1),
    ('ATL-ORD-260312-001', 'Pulse USB-C 100W Cable 2m', 'SKU-ATLAS-CBL-2M', 'IST-ESN-PICK-01', 1, 0, 2),
    ('ATL-ORD-260312-003', 'Pulse USB-C 100W Cable 2m', 'SKU-ATLAS-CBL-2M', 'IST-ESN-PICK-01', 2, 0, 1)
)
insert into public.picking_items (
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
  ts.task_id,
  ts.user_id,
  ir.column2,
  ir.column3,
  ir.column4,
  ir.column5,
  ir.column6,
  ir.column7
from task_src ts
join item_rows ir on ir.column1 = ts.order_id
on conflict (user_id, task_id, sku, location) do update
set
  product_name = excluded.product_name,
  requested_qty = excluded.requested_qty,
  picked_qty = excluded.picked_qty,
  line_no = excluded.line_no;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
warehouse_src as (
  select id as warehouse_id, user_id
  from public.warehouses
  where user_id = (select user_id from founder)
    and code = 'IST-ESN'
)
insert into public.cycle_counts (
  user_id,
  count_no,
  warehouse_id,
  status,
  scheduled_at,
  counted_by,
  note
)
select
  ws.user_id,
  'CC-20260312-ATLAS-01',
  ws.warehouse_id,
  'draft',
  now() + interval '2 hours',
  'Warehouse Operator',
  'Showcase sayim oturumu'
from warehouse_src ws
on conflict (user_id, count_no) do update
set
  warehouse_id = excluded.warehouse_id,
  status = excluded.status,
  scheduled_at = excluded.scheduled_at,
  counted_by = excluded.counted_by,
  note = excluded.note;

with founder as (
  select u.id as user_id
  from auth.users u
  where lower(u.email) = lower('emirhansarta@gmail.com')
),
count_src as (
  select id as cycle_count_id, user_id
  from public.cycle_counts
  where user_id = (select user_id from founder)
    and count_no = 'CC-20260312-ATLAS-01'
),
product_src as (
  select id::text as product_id, sku, name, user_id
  from public.products
  where user_id = (select user_id from founder)
),
count_rows as (
  values
    ('SKU-ATLAS-COF-350', 20, 20, 1),
    ('SKU-ATLAS-DSK-15', 4, 3, 2),
    ('SKU-ATLAS-CBL-2M', 40, 41, 3)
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
  cs.user_id,
  cs.cycle_count_id,
  ps.product_id,
  ps.sku,
  ps.name,
  cr.column2,
  cr.column3,
  cr.column4,
  case
    when cr.column3 <> cr.column2 then 'Fark kontrolu gerekli'
    else null
  end
from count_src cs
join count_rows cr on true
join product_src ps on ps.sku = cr.column1 and ps.user_id = cs.user_id
on conflict (user_id, cycle_count_id, line_no) do update
set
  product_id = excluded.product_id,
  sku = excluded.sku,
  product_name = excluded.product_name,
  expected_qty = excluded.expected_qty,
  counted_qty = excluded.counted_qty,
  note = excluded.note;

select
  'showcase_summary' as section,
  (select count(*) from public.orders o join auth.users u on u.id = o.user_id where lower(u.email) = lower('emirhansarta@gmail.com')) as order_count,
  (select count(*) from public.products p join auth.users u on u.id = p.user_id where lower(u.email) = lower('emirhansarta@gmail.com')) as product_count,
  (select count(*) from public.warehouses w join auth.users u on u.id = w.user_id where lower(u.email) = lower('emirhansarta@gmail.com')) as warehouse_count,
  (select count(*) from public.shipments s join auth.users u on u.id = s.user_id where lower(u.email) = lower('emirhansarta@gmail.com')) as shipment_count,
  (select count(*) from public.invoices i join auth.users u on u.id = i.user_id where lower(u.email) = lower('emirhansarta@gmail.com')) as invoice_count;
