create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  name text not null,
  age integer not null check (age > 0),
  gender text not null,
  daily_calorie_goal integer not null check (daily_calorie_goal > 0),
  level integer not null default 1,
  xp integer not null default 0
);

alter table public.profiles enable row level security;

revoke all on public.profiles from anon, authenticated;
grant select, insert, update, delete on public.profiles to authenticated;

create policy "Users can read their own profile"
  on public.profiles for select to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can create their own profile"
  on public.profiles for insert to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update their own profile"
  on public.profiles for update to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete their own profile"
  on public.profiles for delete to authenticated
  using ((select auth.uid()) = user_id);

alter publication supabase_realtime add table public.profiles;
