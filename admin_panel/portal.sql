-- Install or upgrade in Supabase SQL Editor as the database owner.
-- Existing profiles.role = admin becomes super admin. Existing reference
-- records start unpublished until checked. IDs must have insert defaults.
-- Apply user_recycling.sql afterward to enable in-app recycling reports.
begin;
create schema if not exists eco_admin;
revoke all on schema eco_admin from public, anon, authenticated;

create table if not exists eco_admin.accounts (
  id uuid primary key references auth.users on delete cascade,
  access_level text not null default 'member' check (access_level in ('member','admin','reviewer','editor')),
  suspended boolean not null default false
);
insert into eco_admin.accounts(id,access_level)
select id,'admin' from public.profiles where role='admin' on conflict (id) do nothing;
alter table eco_admin.accounts add column if not exists deleted_at timestamptz;

-- Preserve the item label and totals independently of account membership.
create table if not exists eco_admin.recycling (
  id uuid primary key,
  submission_id text unique,
  item_name text not null check (length(trim(item_name)) > 0),
  material text not null check (length(trim(material)) between 1 and 80),
  quantity integer not null check (quantity > 0),
  recycled_on date not null,
  recorded_by uuid not null
);

create table if not exists eco_admin.events (
  id bigint generated always as identity primary key,
  actor uuid not null,
  administrator text,
  action text not null,
  target text not null,
  details jsonb,
  occurred_at timestamptz default now()
);
create table if not exists eco_admin.publication (
  kind text, target text, state text not null check(state in ('published','draft','archived')),
  note text, checked date, editor text, modified timestamptz default now(),
  primary key(kind,target)
);

create or replace function public.portal_role() returns text language sql stable security definer
set search_path = '' as $$
  select coalesce((select case when suspended or deleted_at is not null then 'suspended' else access_level end
    from eco_admin.accounts where id=auth.uid()), 'member')
$$;

-- Limit direct mobile access even when an older permissive policy exists.
alter table public.profiles enable row level security;
alter table public.submissions enable row level security;
alter table public.waste_items enable row level security;
alter table public.recycling_points enable row level security;
revoke insert,update,delete on public.profiles,public.waste_items,public.recycling_points,
  public.submissions from anon,authenticated,public;
grant insert(user_id,item_name,image_path) on public.submissions to authenticated;
drop policy if exists portal_profile on public.profiles;
create policy portal_profile on public.profiles as restrictive for select to anon,authenticated
  using (id=auth.uid() and public.portal_role()<>'suspended');
drop policy if exists portal_private on public.submissions;
create policy portal_private on public.submissions as restrictive to anon,authenticated
  using (user_id=auth.uid() and public.portal_role()<>'suspended')
  with check (user_id=auth.uid() and public.portal_role()<>'suspended'
    and status='pending' and reviewed_by is null and reviewed_at is null
    and admin_comment is null and length(trim(item_name))>0
    and split_part(image_path,'/',1)=auth.uid()::text);
drop policy if exists portal_submit on public.submissions;
create policy portal_submit on public.submissions for insert to authenticated with check(user_id=auth.uid());
drop policy if exists portal_history on public.submissions;
create policy portal_history on public.submissions for select to authenticated using(user_id=auth.uid());

update storage.buckets set public=false, file_size_limit=10485760,
  allowed_mime_types=array['image/jpeg','image/png','image/webp'] where id='submission-images';
drop policy if exists portal_photo_scope on storage.objects;
create policy portal_photo_scope on storage.objects as restrictive for select to anon,authenticated
  using(bucket_id<>'submission-images' or (public.portal_role()<>'suspended'
  and (split_part(name,'/',1)=auth.uid()::text or public.portal_role() in ('admin','reviewer'))));
drop policy if exists portal_photo_review on storage.objects;
create policy portal_photo_review on storage.objects for select to authenticated
  using(bucket_id='submission-images' and public.portal_role() in ('admin','reviewer'));
drop policy if exists portal_photo_upload on storage.objects;
create policy portal_photo_upload on storage.objects as restrictive for insert to anon,authenticated
  with check(bucket_id<>'submission-images' or (public.portal_role()<>'suspended'
    and split_part(name,'/',1)=auth.uid()::text and name ~* '\.(jpe?g|webp|png)$'));
drop policy if exists portal_photo_lock on storage.objects;
create policy portal_photo_lock on storage.objects as restrictive for update to anon,authenticated
  using(bucket_id<>'submission-images') with check(bucket_id<>'submission-images');
drop policy if exists portal_photo_retain on storage.objects;
create policy portal_photo_retain on storage.objects as restrictive for delete to anon,authenticated
  using(bucket_id<>'submission-images');

create or replace function public.portal_published(section text, record_id text) returns boolean
language sql stable security definer set search_path='' as $$
  select exists(select from eco_admin.publication where kind=section and target=record_id and state='published')
$$;
drop policy if exists portal_guide on public.waste_items;
create policy portal_guide on public.waste_items as restrictive for select to anon,authenticated
  using(public.portal_published('guide',id::text));
drop policy if exists portal_points on public.recycling_points;
create policy portal_points on public.recycling_points as restrictive for select to anon,authenticated
  using(public.portal_published('points',id::text));
drop policy if exists portal_read_guide on public.waste_items;
create policy portal_read_guide on public.waste_items for select to anon,authenticated using(true);
drop policy if exists portal_read_points on public.recycling_points;
create policy portal_read_points on public.recycling_points for select to anon,authenticated using(true);

create or replace function public.portal_data() returns jsonb language plpgsql stable security definer
set search_path='' as $$
declare
  level text := public.portal_role();
  result jsonb;
begin
  if level not in ('admin','reviewer','editor') then raise exception 'Administrator access required.'; end if;
  select jsonb_build_object('role',level,'name',raw_user_meta_data->>'full_name','email',email)
    into result from auth.users where id=auth.uid();
  if level in ('admin','reviewer') then
    result := result || jsonb_build_object('items',(
      select jsonb_agg(jsonb_build_object('id',s.id::text,'item_name',s.item_name,'status',s.status,
        'image_path',s.image_path,'user_id',s.user_id,'submitted_at',s.submitted_at,
        'reviewed_at',s.reviewed_at,'admin_comment',s.admin_comment,'reviewed_by',s.reviewed_by,
        'name',u.raw_user_meta_data->>'full_name','email',u.email,'reviewer',r.email)
        order by s.submitted_at desc) from public.submissions s
        left join auth.users u on u.id=s.user_id left join auth.users r on r.id=s.reviewed_by));
  end if;
  if level='admin' then
    result := result || jsonb_build_object('users',(
      select jsonb_agg(jsonb_build_object('id',u.id,'email',u.email,'name',u.raw_user_meta_data->>'full_name',
        'created_at',u.created_at,'email_confirmed',u.email_confirmed_at is not null,
        'role',coalesce(a.access_level,'member'),'suspended',coalesce(a.suspended,false))
        order by u.created_at desc) from auth.users u left join eco_admin.accounts a on a.id=u.id
        where a.deleted_at is null),
      'can_delete_users',true,
      'recycling', coalesce((select jsonb_agg(r order by recycled_on desc,id)
        from eco_admin.recycling r),'[]'::jsonb));
  end if;
  if level in ('admin','editor') then
    result := result || jsonb_build_object('guide',(
      select jsonb_agg(to_jsonb(g)||coalesce(to_jsonb(p),'{}')||jsonb_build_object('id',g.id::text)
        order by g.name) from public.waste_items g left join eco_admin.publication p
        on p.kind='guide' and p.target=g.id::text),
      'points',(
      select jsonb_agg(to_jsonb(f)||coalesce(to_jsonb(p),'{}')||jsonb_build_object('id',f.id::text)
        order by f.name) from public.recycling_points f left join eco_admin.publication p
        on p.kind='points' and p.target=f.id::text));
  end if;
  return result || jsonb_build_object('events',(
    select jsonb_agg(e order by e.id desc) from eco_admin.events e where level='admin'
    or (level='reviewer' and action in ('review','correction'))
    or (level='editor' and action in ('guide','points')) or actor=auth.uid()));
end $$;

create or replace function public.portal_save(operation text, payload jsonb) returns void
language plpgsql security definer set search_path='' as $$
declare
  level text;
  who text;
  key_id text := payload->>'id';
  previous public.submissions%rowtype;
  remark text := trim(payload->>'comment');
  title text := trim(payload->>'name');
  publication_state text := payload->>'state';
  verified date := nullif(payload->>'checked','')::date;
  materials text[];
  log_data jsonb := payload;
begin
  -- Serialize account changes with decisions and publication checks.
  perform pg_advisory_xact_lock(78421063);
  level := public.portal_role();
  select email into who from auth.users where id=auth.uid();
  if level not in ('admin','reviewer','editor') then raise exception 'Administrator access required.'; end if;
  if operation in ('profile','delete','activate','suspend','role') then
    if exists(select from eco_admin.accounts where id=key_id::uuid and
      (deleted_at is not null or (operation<>'role' and id<>auth.uid() and access_level<>'member'))) then
      raise exception 'This account has changed. Refresh the directory.';
    end if;
  end if;

  if operation='delete' and level='admin' and key_id::uuid<>auth.uid() then
    if coalesce(trim(payload->>'reason'),'')='' then raise exception 'A deletion reason is required.'; end if;
    insert into eco_admin.accounts(id,suspended,deleted_at) values(key_id::uuid,true,now())
      on conflict(id) do update set suspended=true,deleted_at=now();
    update auth.users set banned_until='9999-12-31 00:00:00+00' where id=key_id::uuid;
    delete from auth.sessions where user_id=key_id::uuid;
  elsif operation='recycle' and level='admin' then
    if (payload->>'recycled_on')::date > (now() at time zone 'Asia/Kuala_Lumpur')::date then
      raise exception 'Choose today or a past recycling date.';
    end if;
    if payload->>'submission_id' is not null then
      select * into strict previous from public.submissions
        where id::text=payload->>'submission_id' and status='suitable' for update;
      title := previous.item_name;
      if exists(select from eco_admin.recycling where submission_id=previous.id::text) then
        raise exception 'Recycling already recorded for this submission. Refresh the report.';
      end if;
    end if;
    insert into eco_admin.recycling(id,submission_id,item_name,material,quantity,recycled_on,recorded_by)
      values(key_id::uuid,payload->>'submission_id',title,trim(payload->>'material'),
        (payload->>'quantity')::integer,(payload->>'recycled_on')::date,auth.uid());
    log_data := payload || jsonb_build_object('name',title);
  elsif operation in ('review','correction') and level in ('admin','reviewer') then
    select * into strict previous from public.submissions where id::text=key_id for update;
    if remark is null or remark !~ '[^[:space:]]' or length(remark)>1000 then raise exception 'Enter a comment (1–1000 characters).'; end if;
    if operation='review' and previous.status='pending' and payload->>'decision' in ('suitable','not_suitable') then
      update public.submissions set status=(jsonb_populate_record(previous,jsonb_build_object('status',payload->>'decision'))).status,
        admin_comment=remark, reviewed_by=auth.uid(), reviewed_at=now() where id=previous.id;
    elsif operation='correction' and previous.status<>'pending' and
      previous.admin_comment is not distinct from payload->>'original' then
      update public.submissions set admin_comment=remark where id=previous.id;
    else raise exception 'Review changed or invalid. Refresh and check this item.'; end if;
    log_data := jsonb_build_object('name',previous.item_name,'original',previous.admin_comment,
      'comment',remark,'decision',case when operation='review' then payload->>'decision' else previous.status::text end);
  elsif operation='profile' and (level='admin' or key_id=auth.uid()::text) and length(title)>0 then
    update auth.users set raw_user_meta_data=coalesce(raw_user_meta_data,'{}')||jsonb_build_object('full_name',title)
      where id=key_id::uuid;
    if not found then raise exception 'Account missing.'; end if;
  elsif operation in ('role','suspend','activate') and level='admin' and key_id::uuid<>auth.uid() then
    insert into eco_admin.accounts(id) values(key_id::uuid) on conflict do nothing;
    if operation='role' then
      update eco_admin.accounts set access_level=payload->>'role' where id=key_id::uuid;
      -- Keep legacy profile checks consistent when demoting an administrator.
      if payload->>'role'<>'admin' then
        update public.profiles set role='user' where id=key_id::uuid and role='admin';
      end if;
    else
      if operation='suspend' and coalesce(trim(payload->>'reason'),'')='' then raise exception 'Reason required.'; end if;
      update eco_admin.accounts set suspended=(operation='suspend') where id=key_id::uuid;
    end if;
  elsif operation in ('guide','points') and level in ('admin','editor') then
    if coalesce(title,'') !~ '[^[:space:]]' or (publication_state='published' and
      (verified is null or verified>(now() at time zone 'Asia/Kuala_Lumpur')::date or
       coalesce(payload->>'note','') !~ '[^[:space:]]')) then raise exception 'Check name, verification source and date.'; end if;
    if key_id is not null and (select modified from eco_admin.publication where kind=operation and target=key_id)
      is distinct from (payload->>'modified')::timestamptz then raise exception 'Content changed. Refresh first.'; end if;
    if operation='guide' then
      if coalesce(trim(payload->>'category'),'')='' or coalesce(trim(payload->>'instruction'),'')='' then
        raise exception 'Category and disposal instructions required.'; end if;
      if key_id is null then
        insert into public.waste_items(name,category,disposal_instruction)
          values(title,payload->>'category',payload->>'instruction') returning id::text into key_id;
      else
        update public.waste_items set name=title, category=payload->>'category',
          disposal_instruction=payload->>'instruction' where id::text=key_id;
      end if;
    else
      materials := array(select trim(m) from unnest(string_to_array(payload->>'materials',',')) m where trim(m)<>'');
      if cardinality(materials)=0 or coalesce(trim(payload->>'address'),'')='' or
        coalesce(abs((payload->>'latitude')::numeric),91)>90 or coalesce(abs((payload->>'longitude')::numeric),181)>180
        then raise exception 'Check address, materials and coordinates.'; end if;
      if key_id is null then
        insert into public.recycling_points(name,address,accepted_materials,latitude,longitude,phone_number)
          values(title,payload->>'address',materials,(payload->>'latitude')::numeric,
            (payload->>'longitude')::numeric,nullif(payload->>'phone','')) returning id::text into key_id;
      else
        update public.recycling_points set name=title,address=payload->>'address',accepted_materials=materials,
          latitude=(payload->>'latitude')::numeric,longitude=(payload->>'longitude')::numeric,
          phone_number=nullif(payload->>'phone','') where id::text=key_id;
      end if;
    end if;
    if not found then raise exception 'Record missing.'; end if;
    insert into eco_admin.publication values(operation,key_id,publication_state,trim(payload->>'note'),verified,who,now())
      on conflict(kind,target) do update set state=excluded.state,note=excluded.note,checked=excluded.checked,
        editor=excluded.editor,modified=excluded.modified;
  else raise exception 'Action unavailable.'; end if;
  insert into eco_admin.events(actor,administrator,action,target,details)
    values(auth.uid(),who,operation,key_id,log_data);
end $$;
revoke all on function public.portal_data(),public.portal_save(text,jsonb) from public,anon;
grant execute on function public.portal_data(),public.portal_save(text,jsonb) to authenticated;
commit;
