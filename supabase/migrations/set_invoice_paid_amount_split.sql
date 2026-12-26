create or replace function public.set_invoice_paid_amount_split(p_invoice_id uuid, p_new_paid numeric, p_payments jsonb)
returns public.invoices language plpgsql security definer set search_path to '' as $f$
declare
  v_invoice public.invoices;
  v_item jsonb;
  v_current numeric(12,2);
  v_delta numeric(12,2);
  v_running numeric(12,2);
begin
  if auth.uid() is null then raise exception 'المستخدم غير مسجل الدخول'; end if;
  if p_payments is null or jsonb_array_length(p_payments) = 0 then raise exception 'لازم تحدد طريقة دفع واحدة على الأقل'; end if;
  select * into v_invoice from public.invoices where id = p_invoice_id for update;
  if not found then raise exception 'الفاتورة غير موجودة'; end if;
  select coalesce(sum(amount), 0) into v_current from public.invoice_payment_collections(p_invoice_id);
  v_delta := round(p_new_paid - v_current, 2);
  if exists (select 1 from jsonb_array_elements(p_payments) e where coalesce(round((e->>'amount')::numeric, 2), 0) <= 0) then raise exception 'قيمة كل طريقة دفع لازم تكون أكبر من صفر'; end if;
  if v_delta is null or v_delta <= 0 or v_delta <> (select sum(round((e->>'amount')::numeric, 2)) from jsonb_array_elements(p_payments) e) then
    raise exception 'مجموع طرق الدفع لازم يساوي الزيادة في المبلغ المدفوع';
  end if;
  v_running := v_current;
  for v_item in select * from jsonb_array_elements(p_payments) loop
    v_running := v_running + round((v_item->>'amount')::numeric, 2);
    v_invoice := public.set_invoice_paid_amount(p_invoice_id, v_running, (v_item->>'payment_method')::public.payment_method);
  end loop;
  return v_invoice;
end $f$;
revoke execute on function public.set_invoice_paid_amount_split(uuid, numeric, jsonb) from public, anon;
grant execute on function public.set_invoice_paid_amount_split(uuid, numeric, jsonb) to authenticated, service_role;
