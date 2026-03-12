-- Release temizligi: eski test/demo hesaplarini ve bagli davetleri temizler.
-- SQL Editor'da calistirmadan once EMAIL listesini gozden gecir.

with target_emails(email) as (
  values
    ('test@test.com'),
    ('test2@gmail.com'),
    ('demo@marketplace.local'),
    ('owner@demo.com'),
    ('manager@demo.com'),
    ('operator@demo.com'),
    ('viewer@demo.com')
)
delete from public.team_invites ti
using target_emails te
where lower(ti.invited_email) = lower(te.email);

with target_emails(email) as (
  values
    ('test@test.com'),
    ('test2@gmail.com'),
    ('demo@marketplace.local'),
    ('owner@demo.com'),
    ('manager@demo.com'),
    ('operator@demo.com'),
    ('viewer@demo.com')
)
delete from auth.users u
using target_emails te
where lower(u.email) = lower(te.email);

delete from public.profiles p
where not exists (
  select 1
  from auth.users u
  where u.id = p.id
);

delete from public.company_settings cs
where not exists (
  select 1
  from auth.users u
  where u.id = cs.user_id
);

delete from public.notification_settings ns
where not exists (
  select 1
  from auth.users u
  where u.id = ns.user_id
);

select
  u.email,
  p.role,
  p.tenant_id,
  p.company_name
from auth.users u
left join public.profiles p on p.id = u.id
order by u.created_at desc
limit 20;
