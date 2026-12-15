-- Comment threads for the Prosper purchase card site.
-- Run once in the Supabase SQL editor. Safe to read: no secrets here.

create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null check (char_length(btrim(name)) between 2 and 30),
  created_at timestamptz not null default now()
);

create table public.comments (
  id bigint generated always as identity primary key,
  line int not null check (line > 0),               -- the purchase's line number on the site
  user_id uuid not null default auth.uid() references public.profiles(id) on delete cascade,
  body text not null check (char_length(btrim(body)) between 1 and 1000),
  hidden boolean not null default false,
  created_at timestamptz not null default now()
);
create index comments_line_idx on public.comments (line, created_at);
create index comments_recent_idx on public.comments (created_at desc);

create table public.reports (
  comment_id bigint not null references public.comments on delete cascade,
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  created_at timestamptz not null default now(),
  primary key (comment_id, user_id)
);

create table public.admins (
  user_id uuid primary key references auth.users on delete cascade
);

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = '' as
$$ select exists (select 1 from public.admins where user_id = (select auth.uid())) $$;

-- Every new comment: stamp it honestly and slow down floods.
create or replace function public.comment_guard() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  new.user_id := auth.uid();
  new.hidden := false;
  new.created_at := now();
  new.body := btrim(new.body);
  if exists (select 1 from public.comments where user_id = new.user_id and created_at > now() - interval '30 seconds') then
    raise exception 'Please wait half a minute before posting again.';
  end if;
  if (select count(*) from public.comments where user_id = new.user_id and created_at > now() - interval '1 day') >= 30 then
    raise exception 'You have reached today''s limit for comments.';
  end if;
  return new;
end $$;
create trigger comment_guard before insert on public.comments
  for each row execute function public.comment_guard();

-- Three reports from different people hide a comment until an admin looks.
create or replace function public.report_guard() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  if (select count(*) from public.reports where comment_id = new.comment_id) >= 3 then
    update public.comments set hidden = true where id = new.comment_id;
  end if;
  return new;
end $$;
create trigger report_guard after insert on public.reports
  for each row execute function public.report_guard();

alter table public.profiles enable row level security;
alter table public.comments enable row level security;
alter table public.reports  enable row level security;
alter table public.admins   enable row level security;   -- no policies: nobody reads it through the API

create policy "names are public"      on public.profiles for select to anon, authenticated using (true);
create policy "make your own profile" on public.profiles for insert to authenticated with check (id = (select auth.uid()));
create policy "rename yourself"       on public.profiles for update to authenticated using (id = (select auth.uid())) with check (id = (select auth.uid()));

create policy "read visible comments" on public.comments for select to anon, authenticated
  using (not hidden or user_id = (select auth.uid()) or (select public.is_admin()));
create policy "post as yourself"      on public.comments for insert to authenticated with check (user_id = (select auth.uid()));
create policy "delete own or admin"   on public.comments for delete to authenticated
  using (user_id = (select auth.uid()) or (select public.is_admin()));
create policy "admin can unhide"      on public.comments for update to authenticated
  using ((select public.is_admin())) with check ((select public.is_admin()));

create policy "report once each"      on public.reports for insert to authenticated with check (user_id = (select auth.uid()));

-- One row per purchase that has visible comments.
create view public.threads with (security_invoker = on) as
  select line, count(*)::int as n, max(created_at) as last_at
  from public.comments where not hidden group by line;

grant select on public.profiles, public.comments, public.threads to anon, authenticated;
grant insert, update on public.profiles to authenticated;
grant insert, update, delete on public.comments to authenticated;
grant insert on public.reports to authenticated;
revoke execute on function public.comment_guard(), public.report_guard() from public, anon, authenticated;
grant execute on function public.is_admin() to anon, authenticated;
