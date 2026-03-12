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
