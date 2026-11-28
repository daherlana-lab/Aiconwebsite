-- Run ONCE in Supabase SQL Editor if you already ran schema.sql earlier.
create table public.office_settings(
  id int primary key default 1 check (id=1),
  enabled boolean not null default false, name text default 'Office',
  lat double precision, lng double precision, radius_m int not null default 150);
insert into public.office_settings(id) values(1) on conflict do nothing;
alter table public.office_settings enable row level security;
create policy "settings read" on public.office_settings for select to authenticated using (true);
create policy "settings admin update" on public.office_settings for update to authenticated using (public.is_admin()) with check (public.is_admin());
alter table public.attendance add column if not exists check_in_distance_m int;
drop function if exists public.check_in();
create function public.check_in(p_lat double precision default null, p_lng double precision default null, p_acc double precision default null)
returns public.attendance language plpgsql security definer set search_path=public as $$
declare r public.attendance; s public.office_settings; d double precision;
begin
  select * into s from public.office_settings where id=1;
  if s.enabled then
    if s.lat is null or s.lng is null then raise exception 'The office location has not been set yet.'; end if;
    if p_lat is null or p_lng is null then raise exception 'Location is required to check in.'; end if;
    d := 2*6371000*asin(sqrt(sin(radians(p_lat-s.lat)/2)^2 + cos(radians(s.lat))*cos(radians(p_lat))*sin(radians(p_lng-s.lng)/2)^2));
    if d > s.radius_m then raise exception 'You are about % m from %. Check-in is only allowed within % m.', round(d), s.name, s.radius_m; end if;
  end if;
  insert into public.attendance(user_id,work_date,check_in,check_in_distance_m)
  values(auth.uid(),(now() at time zone 'Asia/Beirut')::date,now(),round(d)) returning * into r;
  return r;
exception when unique_violation then raise exception 'You have already checked in today.';
end $$;
revoke all on function public.check_in(double precision,double precision,double precision) from public, anon;
grant execute on function public.check_in(double precision,double precision,double precision) to authenticated;
