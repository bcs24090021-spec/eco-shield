-- Run after portal.sql. Updates the three existing Sibu listings in place.
begin;
select pg_advisory_xact_lock(78421063);

alter table public.recycling_points
  add column if not exists operator_map_url text,
  add column if not exists google_place_id text;

do $update_centres$
declare
  centre record;
  point_id text;
  tzu_chi_directory constant text :=
    'https://sites.google.com/tzuchi.my/tzu-chi-kuching-recycling/sarawak-recycling-points-centers';
begin
  for centre in
    select * from (values
      ('Tzu Chi Rejang Park', 'Lorong Rejang Park 14, Sibu',
       'Tzu-Chi Recycling Centre Sibu', 'Lot 1605, Lorong Rejang Park 14, 96000 Sibu',
       2.3086417, 111.8383962, '084-349 712', 'https://maps.app.goo.gl/Hc1BCDAKH2WyNAys9',
       'ChIJ2U4yzpZ_9zERJdb36bfMTao', tzu_chi_directory),
      ('Tzu Chi Taman Seduan', 'Lorong Rejang Park 8, Sibu',
       'Rejang Park Recycling Centre', '14, Lor Rejang Park 8, 96000 Sibu',
       2.3076321, 111.8369302, null,
       'https://www.google.com/maps/search/?api=1&query=Rejang+Park+Recycling+Centre%2C+Sibu&query_place_id=ChIJu7XA0DB_9zERN4ED7NVjwjE',
       'ChIJu7XA0DB_9zERN4ED7NVjwjE', 'https://myenvironment.my/sibu/rejang-park-recycling-centre/'),
      ('Tzu Chi Pahlawan Bus Terminal', 'Jalan Pahlawan 7, Sibu',
       'Recycling Centre', 'Jalan Pahlawan 7, 96000 Sibu',
       2.3049929, 111.8506601, '084-349 712', 'https://maps.app.goo.gl/YF1buEajBwYhm4A3A',
       'ChIJD1KqzwR_9zER36J271bjKDs', tzu_chi_directory)
    ) as locations(previous_name, legacy_address, name,address,latitude,longitude,phone,map_url,place_id,source)
  loop
    update public.recycling_points set
      name=centre.name, address=centre.address,
      latitude=centre.latitude, longitude=centre.longitude,
      operator_map_url=centre.map_url, google_place_id=centre.place_id,
      phone_number=centre.phone,
      accepted_materials=case when name=centre.name and address=centre.address
        then accepted_materials else array[]::text[] end
      where name=centre.previous_name or
        (name=centre.name and address in (centre.address, centre.legacy_address))
      returning id::text into point_id;

    if not found then
      insert into public.recycling_points(
        name,address,latitude,longitude,phone_number,accepted_materials,operator_map_url,google_place_id)
        values(centre.name,centre.address,centre.latitude,centre.longitude,centre.phone,array[]::text[],
          centre.map_url,centre.place_id)
        returning id::text into point_id;
    end if;

    insert into eco_admin.publication(kind,target,state,note,checked,editor)
      values('points',point_id,'published',centre.source || ' • ' || centre.map_url,
        (now() at time zone 'Asia/Kuala_Lumpur')::date,'Directory update')
      on conflict(kind,target) do update set
        state=excluded.state,note=excluded.note,checked=excluded.checked,
        editor=excluded.editor,modified=now();
  end loop;
end $update_centres$;
commit;
