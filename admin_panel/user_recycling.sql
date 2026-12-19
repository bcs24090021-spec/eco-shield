-- Apply after portal.sql. The portal already reads all rows in eco_admin.recycling.
begin;

alter table eco_admin.recycling add column if not exists source text not null
  default 'admin' check (source in ('admin', 'app_user'));
alter table public.submissions add column if not exists recycled_on date;

-- Existing entries linked to a submission stay credited on their original date.
update public.submissions s set recycled_on=r.recycled_on
from eco_admin.recycling r
where r.submission_id=s.id::text and s.recycled_on is distinct from r.recycled_on;

create or replace function eco_admin.sync_recycled_on() returns trigger
language plpgsql set search_path='' as $$
begin
  if new.submission_id is not null then
    update public.submissions set recycled_on=new.recycled_on
    where id::text=new.submission_id;
  end if;
  return new;
end $$;

create or replace trigger sync_recycled_on after insert on eco_admin.recycling
  for each row execute function eco_admin.sync_recycled_on();

create or replace function public.report_recycled(target_submission_id text, item_material text)
returns date language plpgsql security definer set search_path='' as $$
declare
  submitter uuid := auth.uid();
  item public.submissions%rowtype;
  report_date date;
begin
  perform pg_advisory_xact_lock(78421063);
  if submitter is null or public.portal_role()='suspended' then
    raise exception 'Sign in with an active account to report recycling.';
  end if;
  select s.* into item from public.submissions s
  where s.id::text=target_submission_id and s.user_id=submitter and s.status='suitable'
  for update;
  if not found then
    raise exception 'This submission is unavailable or has not been approved for recycling.';
  end if;

  -- Returning the existing date makes a retry safe, even across months.
  if item.recycled_on is not null then return item.recycled_on; end if;
  if item_material is null or item_material not in ('Plastic', 'Paper', 'Metal', 'Glass',
    'Electronics', 'Textiles', 'Other', 'Not sure') then
    raise exception 'Choose a material for this item.';
  end if;

  insert into eco_admin.recycling(id,submission_id,item_name,material,quantity,recycled_on,recorded_by,source)
    values(gen_random_uuid(),item.id::text,item.item_name,item_material,1,
      (now() at time zone 'Asia/Kuala_Lumpur')::date,submitter,'app_user')
    on conflict (submission_id) do nothing;
  select r.recycled_on into strict report_date from eco_admin.recycling r
  where r.submission_id=item.id::text;
  return report_date;
end $$;

revoke all on function public.report_recycled(text,text) from public,anon;
grant execute on function public.report_recycled(text,text) to authenticated;
notify pgrst, 'reload schema';
commit;
