create or replace function public.can_access_shared_row(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    auth.uid() = target_user_id
    or exists (
      select 1
      from public.profiles actor
      join public.profiles target on target.id = target_user_id
      where actor.id = auth.uid()
        and (
          (
            actor.tenant_id is not null
            and target.tenant_id = actor.tenant_id
          )
          or (
            actor.tenant_id is null
            and btrim(coalesce(actor.company_name, '')) <> ''
            and lower(coalesce(target.company_name, '')) =
                lower(coalesce(actor.company_name, ''))
          )
        )
    );
$$;

grant execute on function public.can_access_shared_row(uuid) to authenticated;

drop policy if exists "orders_select_own" on public.orders;
create policy "orders_select_own"
on public.orders
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "products_select_own" on public.products;
create policy "products_select_own"
on public.products
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "shipments_select_own" on public.shipments;
create policy "shipments_select_own"
on public.shipments
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "picking_tasks_select_own" on public.picking_tasks;
create policy "picking_tasks_select_own"
on public.picking_tasks
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "picking_items_select_own" on public.picking_items;
create policy "picking_items_select_own"
on public.picking_items
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "stock_movements_select_own" on public.stock_movements;
create policy "stock_movements_select_own"
on public.stock_movements
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "warehouses_select_own" on public.warehouses;
create policy "warehouses_select_own"
on public.warehouses
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "warehouse_bins_select_own" on public.warehouse_bins;
create policy "warehouse_bins_select_own"
on public.warehouse_bins
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "inventory_balances_select_own" on public.inventory_balances;
create policy "inventory_balances_select_own"
on public.inventory_balances
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "stock_reservations_select_own" on public.stock_reservations;
create policy "stock_reservations_select_own"
on public.stock_reservations
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "transfer_orders_select_own" on public.transfer_orders;
create policy "transfer_orders_select_own"
on public.transfer_orders
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "transfer_items_select_own" on public.transfer_items;
create policy "transfer_items_select_own"
on public.transfer_items
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "purchase_orders_select_own" on public.purchase_orders;
create policy "purchase_orders_select_own"
on public.purchase_orders
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "purchase_order_items_select_own" on public.purchase_order_items;
create policy "purchase_order_items_select_own"
on public.purchase_order_items
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "inventory_reorder_rules_select_own" on public.inventory_reorder_rules;
create policy "inventory_reorder_rules_select_own"
on public.inventory_reorder_rules
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "cycle_counts_select_own" on public.cycle_counts;
create policy "cycle_counts_select_own"
on public.cycle_counts
for select
using (public.can_access_shared_row(user_id));

drop policy if exists "cycle_count_items_select_own" on public.cycle_count_items;
create policy "cycle_count_items_select_own"
on public.cycle_count_items
for select
using (public.can_access_shared_row(user_id));

create or replace function public.get_team_members()
returns table (
  entity_id text,
  member_id uuid,
  email text,
  full_name text,
  role text,
  member_status text,
  is_current_user boolean,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_role text;
  actor_company text;
  actor_tenant bigint;
begin
  if actor_id is null then
    raise exception 'Oturum bulunamadi.';
  end if;

  select
    p.role,
    btrim(coalesce(p.company_name, '')),
    p.tenant_id
  into actor_role, actor_company, actor_tenant
  from public.profiles p
  where p.id = actor_id;

  actor_company := coalesce(
    nullif(actor_company, ''),
    (
      select btrim(coalesce(cs.company_name, ''))
      from public.company_settings cs
      where cs.user_id = actor_id
      limit 1
    ),
    ''
  );

  actor_tenant := coalesce(
    actor_tenant,
    (select cs.tenant_id from public.company_settings cs where cs.user_id = actor_id limit 1)
  );

  if actor_role not in ('owner', 'admin') then
    raise exception 'Bu alan ekip yonetim yetkisi gerektirir.';
  end if;

  if actor_tenant is null and actor_company = '' then
    return;
  end if;

  return query
  select listed.entity_id::text,
         listed.member_id::uuid,
         listed.email::text,
         listed.full_name::text,
         listed.role::text,
         listed.member_status::text,
         listed.is_current_user::boolean,
         listed.created_at::timestamptz
  from (
    select
      p.id::text as entity_id,
      p.id::uuid as member_id,
      coalesce(u.email, '')::text as email,
      coalesce(
        nullif(p.full_name, ''),
        split_part(coalesce(u.email, ''), '@', 1)
      )::text as full_name,
      p.role::text as role,
      'active'::text as member_status,
      (p.id = actor_id)::boolean as is_current_user,
      p.created_at::timestamptz,
      0 as sort_index
    from public.profiles p
    left join auth.users u on u.id = p.id
    where (
      actor_tenant is not null and p.tenant_id = actor_tenant
    ) or (
      actor_tenant is null and actor_company <> '' and lower(coalesce(p.company_name, '')) = lower(actor_company)
    )

    union all

    select
      i.id::text as entity_id,
      null::uuid as member_id,
      lower(i.invited_email)::text as email,
      split_part(lower(i.invited_email), '@', 1)::text as full_name,
      i.invited_role::text as role,
      'pending'::text as member_status,
      false::boolean as is_current_user,
      i.created_at::timestamptz,
      1 as sort_index
    from public.team_invites i
    where i.status = 'pending'
      and (
        (actor_tenant is not null and i.tenant_id = actor_tenant)
        or (
          actor_tenant is null
          and actor_company <> ''
          and lower(i.company_name) = lower(actor_company)
        )
      )
  ) as listed
  order by listed.sort_index, listed.created_at;
end;
$$;

create or replace function public.create_team_invite(target_email text, target_role text)
returns table (
  entity_id text,
  member_id uuid,
  email text,
  full_name text,
  role text,
  member_status text,
  is_current_user boolean,
  created_at timestamptz
)
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_role text;
  actor_company text;
  actor_tenant bigint;
  normalized_email text := lower(btrim(coalesce(target_email, '')));
  normalized_role text := lower(btrim(coalesce(target_role, '')));
  invite_row public.team_invites%rowtype;
begin
  if actor_id is null then
    raise exception 'Oturum bulunamadi.';
  end if;

  select
    p.role,
    btrim(coalesce(p.company_name, '')),
    p.tenant_id
  into actor_role, actor_company, actor_tenant
  from public.profiles p
  where p.id = actor_id;

  actor_company := coalesce(
    nullif(actor_company, ''),
    (
      select btrim(coalesce(cs.company_name, ''))
      from public.company_settings cs
      where cs.user_id = actor_id
      limit 1
    ),
    ''
  );

  actor_tenant := coalesce(
    actor_tenant,
    (select cs.tenant_id from public.company_settings cs where cs.user_id = actor_id limit 1)
  );

  if actor_role not in ('owner', 'admin') then
    raise exception 'Bu alan ekip yonetim yetkisi gerektirir.';
  end if;

  if normalized_email = '' or position('@' in normalized_email) = 0 then
    raise exception 'Gecerli bir e-posta girin.';
  end if;

  if normalized_role not in ('admin', 'manager', 'operator', 'viewer') then
    raise exception 'Atanabilir bir rol secin.';
  end if;

  if actor_role = 'admin' and normalized_role = 'admin' then
    raise exception 'Admin rolu yalnizca owner tarafindan atanabilir.';
  end if;

  if actor_company = '' then
    raise exception 'Once firma ayarlarinda sirket adini kaydedin.';
  end if;

  if actor_tenant is null then
    actor_tenant := public.ensure_current_team_context(actor_company);
  end if;

  if exists (
    select 1
    from auth.users u
    join public.profiles p on p.id = u.id
    where lower(coalesce(u.email, '')) = normalized_email
      and (
        (actor_tenant is not null and p.tenant_id = actor_tenant)
        or (
          actor_tenant is null
          and lower(coalesce(p.company_name, '')) = lower(actor_company)
        )
      )
  ) then
    raise exception 'Bu e-posta zaten ekibe ait aktif bir hesaba bagli.';
  end if;

  select *
  into invite_row
  from public.team_invites i
  where i.status = 'pending'
    and lower(i.invited_email) = normalized_email
    and (
      (actor_tenant is not null and i.tenant_id = actor_tenant)
      or (
        actor_tenant is null
        and lower(i.company_name) = lower(actor_company)
      )
    )
  limit 1;

  if found then
    update public.team_invites
    set invited_role = normalized_role,
        invited_by = actor_id,
        company_name = actor_company,
        tenant_id = actor_tenant,
        expires_at = now() + interval '14 days'
    where id = invite_row.id
    returning * into invite_row;
  else
    insert into public.team_invites (
      tenant_id,
      company_name,
      invited_email,
      invited_role,
      invited_by
    )
    values (
      actor_tenant,
      actor_company,
      normalized_email,
      normalized_role,
      actor_id
    )
    returning * into invite_row;
  end if;

  return query
  select
    invite_row.id::text,
    null::uuid,
    lower(invite_row.invited_email)::text,
    split_part(lower(invite_row.invited_email), '@', 1)::text,
    invite_row.invited_role::text,
    'pending'::text,
    false::boolean,
    invite_row.created_at::timestamptz;
end;
$$;

create or replace function public.user_has_workspace_data(target_user_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    exists (select 1 from public.orders where user_id = target_user_id)
    or exists (select 1 from public.products where user_id = target_user_id)
    or exists (select 1 from public.shipments where user_id = target_user_id)
    or exists (select 1 from public.warehouses where user_id = target_user_id)
    or exists (select 1 from public.stock_movements where user_id = target_user_id)
    or exists (select 1 from public.transfer_orders where user_id = target_user_id)
    or exists (select 1 from public.purchase_orders where user_id = target_user_id)
    or exists (select 1 from public.cycle_counts where user_id = target_user_id);
$$;

grant execute on function public.user_has_workspace_data(uuid) to authenticated;

create or replace function public.claim_team_invites()
returns integer
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_email text;
  actor_name text;
  current_company text := '';
  current_tenant bigint;
  invite_row public.team_invites%rowtype;
  applied_count integer := 0;
  already_aligned boolean := false;
begin
  if actor_id is null then
    return 0;
  end if;

  select
    u.email,
    coalesce(
      nullif(u.raw_user_meta_data ->> 'name', ''),
      nullif(u.raw_user_meta_data ->> 'full_name', ''),
      split_part(coalesce(u.email, ''), '@', 1)
    )
  into actor_email, actor_name
  from auth.users u
  where u.id = actor_id;

  if actor_email is null or actor_email = '' then
    return 0;
  end if;

  select *
  into invite_row
  from public.team_invites i
  where i.status = 'pending'
    and lower(i.invited_email) = lower(actor_email)
    and i.expires_at > now()
  order by i.created_at desc
  limit 1;

  if invite_row.id is null then
    return 0;
  end if;

  select
    btrim(coalesce(p.company_name, '')),
    p.tenant_id
  into current_company, current_tenant
  from public.profiles p
  where p.id = actor_id;

  current_company := coalesce(current_company, '');

  already_aligned := (
    (invite_row.tenant_id is not null and current_tenant = invite_row.tenant_id)
    or (
      current_company <> ''
      and lower(current_company) = lower(coalesce(invite_row.company_name, ''))
    )
  );

  if (current_tenant is not null or current_company <> '') and not already_aligned then
    if public.user_has_workspace_data(actor_id) then
      raise exception 'Bu hesap baska bir ekipte veri uretti. Yeni bir e-posta ile kaydolun veya eski hesabi temizleyin.';
    end if;
  end if;

  insert into public.profiles (id, full_name, company_name, tenant_id, role)
  values (
    actor_id,
    actor_name,
    invite_row.company_name,
    invite_row.tenant_id,
    invite_row.invited_role
  )
  on conflict (id) do update
  set full_name = coalesce(nullif(public.profiles.full_name, ''), excluded.full_name),
      company_name = excluded.company_name,
      tenant_id = excluded.tenant_id,
      role = excluded.role;

  insert into public.company_settings (user_id, tenant_id, company_name)
  values (
    actor_id,
    invite_row.tenant_id,
    coalesce(invite_row.company_name, '')
  )
  on conflict (user_id) do update
  set company_name = case
        when btrim(coalesce(excluded.company_name, '')) <> '' then excluded.company_name
        else public.company_settings.company_name
      end,
      tenant_id = excluded.tenant_id;

  update public.team_invites
  set status = 'accepted',
      accepted_by = actor_id,
      accepted_at = now()
  where id = invite_row.id;

  applied_count := 1;
  return applied_count;
end;
$$;

grant execute on function public.claim_team_invites() to authenticated;
