-- AICON Partners staff portal. Paste into Supabase > SQL Editor > Run.
create table public.profiles(
  id uuid primary key references auth.users on delete cascade,
  full_name text not null default '', email text,
  role text not null default 'employee' check (role in ('employee','admin')),
  created_at timestamptz not null default now());

create function public.is_admin() returns boolean language sql security definer stable set search_path=public as
$$ select exists(select 1 from public.profiles where id=auth.uid() and role='admin') $$;

create function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,email,full_name)
  values(new.id,new.email,coalesce(new.raw_user_meta_data->>'full_name',split_part(new.email,'@',1)));
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();

create table public.reports(
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  full_name text not null, report_date date not null, project_name text not null,
  tasks_completed text not null, work_description text,
  tasks_in_progress text, challenges text, tasks_next_day text, links text, notes text,
  files jsonb not null default '[]', created_at timestamptz not null default now());
create index on public.reports(report_date desc);
create index on public.reports(user_id);

create table public.attendance(
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  work_date date not null, check_in timestamptz not null, check_out timestamptz, check_in_distance_m int,
  total_hours numeric generated always as (round(extract(epoch from (check_out-check_in))/3600.0,2)) stored,
  unique(user_id,work_date));
create index on public.attendance(work_date desc);

alter table public.profiles enable row level security;
alter table public.reports enable row level security;
alter table public.attendance enable row level security;

create policy "profiles read" on public.profiles for select to authenticated using (id=auth.uid() or public.is_admin());
create policy "reports insert own" on public.reports for insert to authenticated with check (user_id=auth.uid());
create policy "reports read" on public.reports for select to authenticated using (user_id=auth.uid() or public.is_admin());
create policy "attendance read" on public.attendance for select to authenticated using (user_id=auth.uid() or public.is_admin());

-- Attendance is written only by these functions, so times always come from the server clock (Beirut day).
create table public.office_settings(
  id int primary key default 1 check (id=1),
  enabled boolean not null default false, name text default 'Office',
  lat double precision, lng double precision, radius_m int not null default 150);
insert into public.office_settings(id) values(1) on conflict do nothing;
alter table public.office_settings enable row level security;
create policy "settings read" on public.office_settings for select to authenticated using (true);
create policy "settings admin update" on public.office_settings for update to authenticated using (public.is_admin()) with check (public.is_admin());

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

create function public.check_out() returns public.attendance language plpgsql security definer set search_path=public as $$
declare r public.attendance;
begin
  update public.attendance set check_out=now()
  where user_id=auth.uid() and work_date=(now() at time zone 'Asia/Beirut')::date and check_out is null
  returning * into r;
  if not found then raise exception 'No open check-in found for today.'; end if;
  return r;
end $$;
revoke all on function public.check_out() from public, anon;
grant execute on function public.check_out() to authenticated;

insert into storage.buckets(id,name,public) values('report-files','report-files',false) on conflict do nothing;
create policy "files upload own folder" on storage.objects for insert to authenticated
  with check (bucket_id='report-files' and (storage.foldername(name))[1]=auth.uid()::text);
create policy "files read own or admin" on storage.objects for select to authenticated
  using (bucket_id='report-files' and ((storage.foldername(name))[1]=auth.uid()::text or public.is_admin()));
