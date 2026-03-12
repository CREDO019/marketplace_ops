drop policy if exists "company_settings_select_own" on public.company_settings;
create policy "company_settings_select_own"
on public.company_settings
for select
using (public.can_access_shared_row(user_id));

create or replace function public.get_team_company_settings()
returns table (
  id bigint,
  user_id uuid,
  tenant_id bigint,
  company_name text,
  tax_number text,
  tax_office text,
  address text,
  city text,
  country text,
  e_invoice_type text,
  einvoice_provider text,
  auto_invoice_for_marketplace_orders boolean,
  created_at timestamptz,
  updated_at timestamptz
)
language sql
stable
security definer
set search_path = public, auth
as $$
  with actor_context as (
    select *
    from public.resolve_user_team_context(auth.uid())
  ),
  candidates as (
    select
      cs.*,
      case
        when p.role = 'owner' then 0
        when p.role = 'admin' then 1
        else 2
      end as role_rank,
      (
        case when btrim(coalesce(cs.company_name, '')) <> '' then 1 else 0 end +
        case when btrim(coalesce(cs.tax_number, '')) <> '' then 1 else 0 end +
        case when btrim(coalesce(cs.tax_office, '')) <> '' then 1 else 0 end +
        case when btrim(coalesce(cs.address, '')) <> '' then 1 else 0 end +
        case when btrim(coalesce(cs.city, '')) <> '' then 1 else 0 end +
        case when btrim(coalesce(cs.country, '')) <> '' then 1 else 0 end +
        case when coalesce(cs.e_invoice_type, 'none') <> 'none' then 1 else 0 end +
        case when btrim(coalesce(cs.einvoice_provider, '')) <> '' then 1 else 0 end
      ) as completeness
    from public.company_settings cs
    left join public.profiles p on p.id = cs.user_id
    join actor_context ac on true
    where cs.user_id = auth.uid()
       or (
         ac.tenant_id is not null
         and cs.tenant_id = ac.tenant_id
       )
       or (
         ac.tenant_id is null
         and ac.company_name <> ''
         and lower(coalesce(cs.company_name, '')) = lower(ac.company_name)
       )
  )
  select
    candidates.id,
    candidates.user_id,
    candidates.tenant_id,
    candidates.company_name,
    candidates.tax_number,
    candidates.tax_office,
    candidates.address,
    candidates.city,
    candidates.country,
    candidates.e_invoice_type,
    candidates.einvoice_provider,
    candidates.auto_invoice_for_marketplace_orders,
    candidates.created_at,
    candidates.updated_at
  from candidates
  order by
    candidates.completeness desc,
    candidates.role_rank asc,
    case when candidates.user_id = auth.uid() then 0 else 1 end asc,
    candidates.updated_at desc
  limit 1;
$$;

grant execute on function public.get_team_company_settings() to authenticated;

drop policy if exists "channels_select_own" on public.channels;
create policy "channels_select_own"
on public.channels
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "invoices_select_own" on public.invoices;
create policy "invoices_select_own"
on public.invoices
for select
using (public.can_access_shared_row(user_id));
