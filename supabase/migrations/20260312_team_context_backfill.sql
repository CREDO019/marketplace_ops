create or replace function public.resolve_user_team_context(target_user_id uuid)
returns table (
  tenant_id bigint,
  company_name text
)
language sql
stable
security definer
set search_path = public, auth
as $$
  select
    coalesce(p.tenant_id, cs.tenant_id) as tenant_id,
    coalesce(
      nullif(btrim(coalesce(p.company_name, '')), ''),
      nullif(btrim(coalesce(cs.company_name, '')), ''),
      ''
    ) as company_name
  from auth.users u
  left join public.profiles p on p.id = u.id
  left join public.company_settings cs on cs.user_id = u.id
  where u.id = target_user_id
  limit 1;
$$;

grant execute on function public.resolve_user_team_context(uuid) to authenticated;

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
      from public.resolve_user_team_context(auth.uid()) actor
      join public.resolve_user_team_context(target_user_id) target on true
      where (
        actor.tenant_id is not null
        and target.tenant_id = actor.tenant_id
      ) or (
        actor.tenant_id is null
        and actor.company_name <> ''
        and lower(target.company_name) = lower(actor.company_name)
      )
    );
$$;

grant execute on function public.can_access_shared_row(uuid) to authenticated;

insert into public.profiles (id, full_name, company_name, tenant_id, role)
select
  u.id,
  coalesce(
    nullif(u.raw_user_meta_data ->> 'name', ''),
    nullif(u.raw_user_meta_data ->> 'full_name', ''),
    split_part(coalesce(u.email, ''), '@', 1)
  ) as full_name,
  coalesce(
    nullif(btrim(coalesce(cs.company_name, '')), ''),
    nullif(btrim(coalesce(invite.company_name, '')), ''),
    nullif(btrim(coalesce(u.raw_user_meta_data ->> 'company_name', '')), ''),
    ''
  ) as company_name,
  coalesce(
    cs.tenant_id,
    invite.tenant_id,
    case
      when nullif(u.raw_user_meta_data ->> 'tenant_id', '') ~ '^[0-9]+$'
        then (u.raw_user_meta_data ->> 'tenant_id')::bigint
      else null
    end
  ) as tenant_id,
  case
    when lower(coalesce(invite.invited_role, '')) in (
      'owner', 'admin', 'manager', 'operator', 'viewer'
    ) then lower(invite.invited_role)
    when lower(coalesce(u.raw_user_meta_data ->> 'role', '')) in (
      'owner', 'admin', 'manager', 'operator', 'viewer'
    ) then lower(u.raw_user_meta_data ->> 'role')
    when cs.user_id is not null then 'owner'
    else 'viewer'
  end as role
from auth.users u
left join public.profiles p on p.id = u.id
left join public.company_settings cs on cs.user_id = u.id
left join lateral (
  select
    i.company_name,
    i.tenant_id,
    i.invited_role
  from public.team_invites i
  where lower(i.invited_email) = lower(coalesce(u.email, ''))
     or i.accepted_by = u.id
  order by
    case
      when i.status = 'accepted' then 0
      when i.status = 'pending' then 1
      else 2
    end,
    i.created_at desc
  limit 1
) invite on true
where p.id is null;

insert into public.company_settings (user_id, tenant_id, company_name)
select
  p.id,
  p.tenant_id,
  coalesce(p.company_name, '')
from public.profiles p
left join public.company_settings cs on cs.user_id = p.id
where cs.user_id is null;
