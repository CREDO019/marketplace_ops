-- Release ekip kurulumu:
-- 1) founder_email alanini kendi kurucu hesabinla degistir.
-- 2) SQL Editor'da bu dosyayi calistir.
-- 3) Davet edilen hesaplar uygulama icinden kayit olup role claim edebilir.

do $$
begin
  if not exists (
    select 1
    from auth.users
    where lower(email) = lower('emirhansarta@gmail.com')
  ) then
    raise exception
      'release_showcase_accounts.sql icindeki founder_email alanini kendi kurucu e-postanla degistir.';
  end if;
end $$;

with config as (
  select
    'emirhansarta@gmail.com'::text as founder_email,
    'Kurucu Hesabi'::text as founder_name,
    'Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.'::text as company_name,
    '3456789012'::text as tax_number,
    'Maslak'::text as tax_office,
    'Maslak Mah. Buyukdere Cad. No:237 Kat:11 Sariyer/Istanbul'::text as address,
    'Istanbul'::text as city,
    'Turkiye'::text as country,
    'e_invoice_and_archive'::text as e_invoice_type,
    'Kolaysoft'::text as einvoice_provider
),
next_tenant as (
  select
    coalesce(max(existing_tenant_id), 0) + 1 as tenant_id
  from (
    select tenant_id as existing_tenant_id from public.profiles
    union all
    select tenant_id as existing_tenant_id from public.company_settings
  ) tenants
),
founder_context as (
  select
    u.id as user_id,
    coalesce(p.tenant_id, cs.tenant_id, nt.tenant_id) as tenant_id,
    c.*
  from config c
  join auth.users u
    on lower(u.email) = lower(c.founder_email)
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
  cross join next_tenant nt
)
insert into public.profiles (
  id,
  full_name,
  company_name,
  tenant_id,
  role
)
select
  fc.user_id,
  fc.founder_name,
  fc.company_name,
  fc.tenant_id,
  'owner'
from founder_context fc
on conflict (id) do update
set
  full_name = excluded.full_name,
  company_name = excluded.company_name,
  tenant_id = excluded.tenant_id,
  role = 'owner';

with config as (
  select
    'emirhansarta@gmail.com'::text as founder_email,
    'Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.'::text as company_name,
    '3456789012'::text as tax_number,
    'Maslak'::text as tax_office,
    'Maslak Mah. Buyukdere Cad. No:237 Kat:11 Sariyer/Istanbul'::text as address,
    'Istanbul'::text as city,
    'Turkiye'::text as country,
    'e_invoice_and_archive'::text as e_invoice_type,
    'Kolaysoft'::text as einvoice_provider
),
next_tenant as (
  select
    coalesce(max(existing_tenant_id), 0) + 1 as tenant_id
  from (
    select tenant_id as existing_tenant_id from public.profiles
    union all
    select tenant_id as existing_tenant_id from public.company_settings
  ) tenants
),
founder_context as (
  select
    u.id as user_id,
    coalesce(p.tenant_id, cs.tenant_id, nt.tenant_id) as tenant_id,
    c.*
  from config c
  join auth.users u
    on lower(u.email) = lower(c.founder_email)
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
  cross join next_tenant nt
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
  fc.user_id,
  fc.tenant_id,
  fc.company_name,
  fc.tax_number,
  fc.tax_office,
  fc.address,
  fc.city,
  fc.country,
  fc.e_invoice_type,
  fc.einvoice_provider,
  true
from founder_context fc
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

with config as (
  select
    'emirhansarta@gmail.com'::text as founder_email,
    'Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.'::text as company_name
),
next_tenant as (
  select
    coalesce(max(existing_tenant_id), 0) + 1 as tenant_id
  from (
    select tenant_id as existing_tenant_id from public.profiles
    union all
    select tenant_id as existing_tenant_id from public.company_settings
  ) tenants
),
founder_context as (
  select
    u.id as user_id,
    coalesce(p.tenant_id, cs.tenant_id, nt.tenant_id) as tenant_id,
    c.company_name
  from config c
  join auth.users u
    on lower(u.email) = lower(c.founder_email)
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
  cross join next_tenant nt
),
showcase_invites(email, role_name) as (
  values
    ('finance.admin@atlasfulfillment.com', 'admin'),
    ('ops.manager@atlasfulfillment.com', 'manager'),
    ('warehouse.operator@atlasfulfillment.com', 'operator'),
    ('audit.viewer@atlasfulfillment.com', 'viewer')
)
delete from public.team_invites ti
using founder_context fc, showcase_invites si
where ti.status = 'pending'
  and coalesce(ti.tenant_id, -1) = coalesce(fc.tenant_id, -1)
  and lower(ti.company_name) = lower(fc.company_name)
  and lower(ti.invited_email) = lower(si.email);

with config as (
  select
    'emirhansarta@gmail.com'::text as founder_email,
    'Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.'::text as company_name
),
next_tenant as (
  select
    coalesce(max(existing_tenant_id), 0) + 1 as tenant_id
  from (
    select tenant_id as existing_tenant_id from public.profiles
    union all
    select tenant_id as existing_tenant_id from public.company_settings
  ) tenants
),
founder_context as (
  select
    u.id as user_id,
    coalesce(p.tenant_id, cs.tenant_id, nt.tenant_id) as tenant_id,
    c.company_name
  from config c
  join auth.users u
    on lower(u.email) = lower(c.founder_email)
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
  cross join next_tenant nt
),
showcase_invites(email, role_name) as (
  values
    ('finance.admin@atlasfulfillment.com', 'admin'),
    ('ops.manager@atlasfulfillment.com', 'manager'),
    ('warehouse.operator@atlasfulfillment.com', 'operator'),
    ('audit.viewer@atlasfulfillment.com', 'viewer')
)
insert into public.team_invites (
  tenant_id,
  company_name,
  invited_email,
  invited_role,
  invited_by,
  status,
  expires_at
)
select
  fc.tenant_id,
  fc.company_name,
  si.email,
  si.role_name,
  fc.user_id,
  'pending',
  now() + interval '30 days'
from founder_context fc
cross join showcase_invites si;

select
  u.email,
  p.role,
  p.tenant_id,
  p.company_name
from auth.users u
join public.profiles p on p.id = u.id
where lower(u.email) = lower('emirhansarta@gmail.com');

select
  invited_email,
  invited_role,
  status,
  expires_at
from public.team_invites
where lower(company_name) = lower('Atlas Fulfillment Teknoloji ve Lojistik Ltd. Sti.')
order by invited_role, invited_email;
