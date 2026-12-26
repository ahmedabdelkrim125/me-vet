begin;

drop trigger if exists trg_notify_main_stock_low on public.main_warehouse_stock;
drop trigger if exists trg_notify_vehicle_low_stock on public.vehicle_stock;

alter table public.invoice_items drop column line_total;
alter table public.invoice_items alter column quantity type numeric;
alter table public.invoice_items
  add column line_total numeric(12,2) generated always as (unit_price * quantity) stored;

alter table public.sales_return_items alter column quantity type numeric;
alter table public.stock_movements alter column quantity type numeric;
alter table public.stock_adjustments alter column quantity type numeric;
alter table public.vehicle_stock alter column quantity type numeric;
alter table public.main_warehouse_stock alter column quantity type numeric;

create trigger trg_notify_main_stock_low
  before insert or update of quantity on public.main_warehouse_stock
  for each row execute function public.notify_main_stock_low();

create trigger trg_notify_vehicle_low_stock
  before insert or update of quantity, min_threshold, low_stock_alerted on public.vehicle_stock
  for each row execute function public.notify_vehicle_low_stock();

do $migration$
declare
  f record;
  g record;
  v_def text;
  v_new oid;
begin
  for f in
    select p.oid, p.proname, p.proacl,
           pg_get_functiondef(p.oid) as def,
           p.oid::regprocedure::text as signature
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.prokind = 'f'
      and pg_get_functiondef(p.oid) ~* 'quantity|qty'
  loop
    v_def := f.def;
    v_def := regexp_replace(v_def, '(->>\s*''quantity''\s*\))::\s*(integer|int)\M', '\1::numeric', 'gi');
    v_def := regexp_replace(v_def, '(quantity\s+)(integer|int)\M', '\1numeric', 'gi');
    v_def := regexp_replace(v_def, '\m(v_quantity|v_already_returned|v_returned|v_old_quantity|v_new_quantity|v_delta|v_qty|v_main)(\s+)(integer|int)\M', '\1\2numeric', 'gi');
    v_def := regexp_replace(v_def, '(end\s*\))::\s*(integer|int)(\s+as\s+restore_(quantity|qty))', '\1::numeric\3', 'gi');
    v_def := regexp_replace(v_def, '(sum\(\s*\w+\.quantity\s*\))::\s*(integer|bigint)', '\1::numeric', 'gi');
    v_def := regexp_replace(v_def, '(sum\(ii\.quantity\)::numeric[^\n]*?,\s*0\))::bigint', '\1::numeric', 'gi');
    v_def := regexp_replace(v_def, '(total_units_sold\s+)bigint', '\1numeric', 'gi');

    continue when v_def = f.def;

    if f.proname in ('deduct_vehicle_stock', 'load_vehicle_stock', 'return_vehicle_stock',
                     'update_vehicle_stock_quantity', 'search_invoices_by_product',
                     'get_rep_performance_stats') then
      execute 'drop function ' || f.signature;
      execute v_def;

      select p.oid into strict v_new
      from pg_proc p
      where p.pronamespace = 'public'::regnamespace and p.proname = f.proname;

      if f.proacl is not null then
        execute format('revoke all on function %s from public', v_new::regprocedure);
        for g in
          select r.rolname
          from pg_roles r
          where r.rolname in ('anon', 'authenticated', 'service_role')
        loop
          execute format('revoke all on function %s from %I', v_new::regprocedure, g.rolname);
        end loop;
        for g in
          select a.grantee, r.rolname
          from aclexplode(f.proacl) a
          left join pg_roles r on r.oid = a.grantee
          where a.privilege_type = 'EXECUTE'
        loop
          execute format(
            'grant execute on function %s to %s',
            v_new::regprocedure,
            case when g.grantee = 0 then 'public' else quote_ident(g.rolname) end
          );
        end loop;
      end if;
    else
      execute v_def;
    end if;
  end loop;

  if exists (
    select 1
    from pg_proc p
    where p.pronamespace = 'public'::regnamespace
      and p.prokind = 'f'
      and pg_get_functiondef(p.oid) ~* '(quantity''\s*\)::\s*int)|(quantity\s+int(eger)?\M)|(v_(quantity|already_returned|returned|old_quantity|new_quantity|delta|qty|main)\s+int(eger)?\M)|(quantity\s*\)::\s*(integer|bigint))'
  ) then
    raise exception 'integer quantity handling is still present in a function';
  end if;
end
$migration$;

notify pgrst, 'reload schema';

commit;
