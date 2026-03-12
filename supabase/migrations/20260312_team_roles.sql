alter table public.profiles
add column if not exists tenant_id bigint;

create index if not exists idx_profiles_tenant_id on public.profiles(tenant_id);
create index if not exists idx_profiles_company_name on public.profiles(lower(company_name));

create table if not exists public.team_invites (
  id uuid primary key default gen_random_uuid(),
  tenant_id bigint,
  company_name text not null,
  invited_email text not null,
  invited_role text not null check (invited_role in (
    'owner',
    'admin',
    'manager',
    'operator',
    'viewer'
  )),
  invited_by uuid not null references auth.users(id) on delete cascade,
  status text not null default 'pending' check (status in (
    'pending',
    'accepted',
    'revoked',
    'expired'
  )),
  accepted_by uuid references auth.users(id) on delete set null,
  accepted_at timestamptz,
  expires_at timestamptz not null default now() + interval '14 days',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists idx_team_invites_tenant_id on public.team_invites(tenant_id);
create index if not exists idx_team_invites_email on public.team_invites(lower(invited_email));
create unique index if not exists idx_team_invites_pending_company_email
on public.team_invites (coalesce(tenant_id, -1), lower(company_name), lower(invited_email))
where status = 'pending';

alter table public.team_invites enable row level security;

drop trigger if exists trg_team_invites_updated_at on public.team_invites;
create trigger trg_team_invites_updated_at
before update on public.team_invites
for each row execute function public.set_updated_at();

create or replace function public.ensure_current_team_context(input_company_name text)
returns bigint
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  normalized_company text := btrim(coalesce(input_company_name, ''));
  actor_tenant bigint;
begin
  if actor_id is null then
    raise exception 'Oturum bulunamadi.';
  end if;

  if normalized_company = '' then
    raise exception 'Firma adi olmadan ekip yapisi olusturulamaz.';
  end if;

  select p.tenant_id
  into actor_tenant
  from public.profiles p
  where p.id = actor_id;

  actor_tenant := coalesce(
    actor_tenant,
    (select cs.tenant_id from public.company_settings cs where cs.user_id = actor_id limit 1)
  );

  if actor_tenant is null then
    actor_tenant := abs(
      (('x' || substr(replace(gen_random_uuid()::text, '-', ''), 1, 15))::bit(60)::bigint)
    );
  end if;

  update public.profiles
  set company_name = normalized_company,
      tenant_id = actor_tenant
  where id = actor_id;

  update public.company_settings
  set company_name = normalized_company,
      tenant_id = actor_tenant
  where user_id = actor_id;

  return actor_tenant;
end;
$$;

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

create or replace function public.set_team_member_role(target_member_id uuid, target_role text)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_role text;
  actor_company text;
  actor_tenant bigint;
  current_target_role text;
  current_target_tenant bigint;
  current_target_company text;
  normalized_role text := lower(btrim(coalesce(target_role, '')));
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

  if target_member_id is null then
    raise exception 'Hedef uye secilmedi.';
  end if;

  if target_member_id = actor_id then
    raise exception 'Kendi rolunu bu ekrandan degistiremezsin.';
  end if;

  if normalized_role not in ('admin', 'manager', 'operator', 'viewer') then
    raise exception 'Owner rolu uygulama icinden atanamaz.';
  end if;

  select
    p.role,
    p.tenant_id,
    btrim(coalesce(p.company_name, ''))
  into current_target_role, current_target_tenant, current_target_company
  from public.profiles p
  where p.id = target_member_id;

  if current_target_role is null then
    raise exception 'Uye bulunamadi.';
  end if;

  if not (
    (actor_tenant is not null and current_target_tenant = actor_tenant)
    or (
      actor_tenant is null
      and actor_company <> ''
      and lower(current_target_company) = lower(actor_company)
    )
  ) then
    raise exception 'Bu uye ayni ekipte degil.';
  end if;

  if actor_role = 'admin' then
    if current_target_role in ('owner', 'admin') then
      raise exception 'Admin, owner veya admin rolunu degistiremez.';
    end if;
    if normalized_role = 'admin' then
      raise exception 'Admin rolu yalnizca owner tarafindan atanabilir.';
    end if;
  end if;

  if actor_role = 'owner' and current_target_role = 'owner' then
    raise exception 'Owner rolu uygulama icinde degistirilemez.';
  end if;

  update public.profiles
  set role = normalized_role
  where id = target_member_id;
end;
$$;

create or replace function public.revoke_team_invite(target_invite_id uuid)
returns void
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_role text;
  actor_company text;
  actor_tenant bigint;
  invite_role text;
  invite_tenant bigint;
  invite_company text;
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

  select i.invited_role, i.tenant_id, i.company_name
  into invite_role, invite_tenant, invite_company
  from public.team_invites i
  where i.id = target_invite_id
    and i.status = 'pending';

  if invite_role is null then
    raise exception 'Bekleyen davet bulunamadi.';
  end if;

  if not (
    (actor_tenant is not null and invite_tenant = actor_tenant)
    or (
      actor_tenant is null
      and actor_company <> ''
      and lower(invite_company) = lower(actor_company)
    )
  ) then
    raise exception 'Bu davet ayni ekibe ait degil.';
  end if;

  if actor_role = 'admin' and invite_role = 'admin' then
    raise exception 'Admin, admin davetini iptal edemez.';
  end if;

  update public.team_invites
  set status = 'revoked'
  where id = target_invite_id;
end;
$$;

create or replace function public.claim_team_invites()
returns integer
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  actor_id uuid := auth.uid();
  actor_email text;
  current_company text;
  current_tenant bigint;
  invite_row public.team_invites%rowtype;
  applied_count integer := 0;
begin
  if actor_id is null then
    return 0;
  end if;

  select u.email into actor_email
  from auth.users u
  where u.id = actor_id;

  if actor_email is null or actor_email = '' then
    return 0;
  end if;

  select
    btrim(coalesce(p.company_name, '')),
    p.tenant_id
  into current_company, current_tenant
  from public.profiles p
  where p.id = actor_id;

  if current_tenant is not null or current_company <> '' then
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

  update public.profiles
  set company_name = invite_row.company_name,
      tenant_id = invite_row.tenant_id,
      role = invite_row.invited_role
  where id = actor_id;

  update public.team_invites
  set status = 'accepted',
      accepted_by = actor_id,
      accepted_at = now()
  where id = invite_row.id;

  update public.company_settings
  set company_name = coalesce(nullif(company_name, ''), invite_row.company_name),
      tenant_id = coalesce(tenant_id, invite_row.tenant_id)
  where user_id = actor_id;

  applied_count := 1;
  return applied_count;
end;
$$;

grant execute on function public.ensure_current_team_context(text) to authenticated;
grant execute on function public.get_team_members() to authenticated;
grant execute on function public.create_team_invite(text, text) to authenticated;
grant execute on function public.set_team_member_role(uuid, text) to authenticated;
grant execute on function public.revoke_team_invite(uuid) to authenticated;
grant execute on function public.claim_team_invites() to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, company_name, tenant_id, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1)),
    coalesce(new.raw_user_meta_data ->> 'company_name', ''),
    case
      when nullif(new.raw_user_meta_data ->> 'tenant_id', '') ~ '^[0-9]+$'
        then (new.raw_user_meta_data ->> 'tenant_id')::bigint
      else null
    end,
    coalesce(new.raw_user_meta_data ->> 'role', 'owner')
  )
  on conflict (id) do nothing;
  return new;
end;
$$;
