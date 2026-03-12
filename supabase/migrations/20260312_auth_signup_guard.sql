create or replace function public.get_signup_gate(target_email text)
returns jsonb
language plpgsql
security definer
set search_path = public, auth
as $$
declare
  normalized_email text := lower(btrim(coalesce(target_email, '')));
  has_pending_invite boolean := false;
  can_bootstrap_owner boolean := false;
begin
  if normalized_email = '' or position('@' in normalized_email) = 0 then
    return jsonb_build_object(
      'allowed', false,
      'bootstrap_owner', false,
      'has_pending_invite', false,
      'reason', 'invalid_email'
    );
  end if;

  select exists (
    select 1
    from public.team_invites i
    where i.status = 'pending'
      and lower(i.invited_email) = normalized_email
      and i.expires_at > now()
  )
  into has_pending_invite;

  select not exists (
    select 1
    from public.profiles p
  )
  into can_bootstrap_owner;

  return jsonb_build_object(
    'allowed', has_pending_invite or can_bootstrap_owner,
    'bootstrap_owner', can_bootstrap_owner and not has_pending_invite,
    'has_pending_invite', has_pending_invite,
    'reason',
      case
        when has_pending_invite then 'invite'
        when can_bootstrap_owner then 'bootstrap_owner'
        else 'invite_required'
      end
  );
end;
$$;

grant execute on function public.get_signup_gate(text) to anon;
grant execute on function public.get_signup_gate(text) to authenticated;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  invite_row public.team_invites%rowtype;
  derived_company_name text := '';
  derived_tenant_id bigint;
  derived_role text := 'viewer';
  is_bootstrap_owner boolean := false;
begin
  select *
  into invite_row
  from public.team_invites i
  where i.status = 'pending'
    and lower(i.invited_email) = lower(coalesce(new.email, ''))
    and i.expires_at > now()
  order by i.created_at desc
  limit 1;

  select not exists (
    select 1
    from public.profiles p
    where p.id <> new.id
  )
  into is_bootstrap_owner;

  if invite_row.id is not null then
    derived_company_name := coalesce(invite_row.company_name, '');
    derived_tenant_id := invite_row.tenant_id;
    derived_role := invite_row.invited_role;
  elsif is_bootstrap_owner then
    derived_company_name := coalesce(new.raw_user_meta_data ->> 'company_name', '');
    derived_tenant_id := case
      when nullif(new.raw_user_meta_data ->> 'tenant_id', '') ~ '^[0-9]+$'
        then (new.raw_user_meta_data ->> 'tenant_id')::bigint
      else null
    end;
    derived_role := 'owner';
  end if;

  insert into public.profiles (id, full_name, company_name, tenant_id, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'name', split_part(new.email, '@', 1)),
    derived_company_name,
    derived_tenant_id,
    derived_role
  )
  on conflict (id) do nothing;

  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();
