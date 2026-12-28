-- =====================================================================
--  Daily News  -  Supabase (PostgreSQL) backend schema
--  Run this whole file once:
--  Supabase Dashboard -> SQL Editor -> New query -> paste -> Run
-- =====================================================================

create extension if not exists pgcrypto;

-- ---------------------------------------------------------------------
-- 0. Small helpers
-- ---------------------------------------------------------------------

-- 6-character room code, e.g. K7M2QX (no 0/O/1/I so it is easy to read out)
create or replace function public.generate_room_code()
returns text
language plpgsql
as $$
declare
  chars text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  result text := '';
  i int;
begin
  for i in 1..6 loop
    result := result || substr(chars, 1 + floor(random() * length(chars))::int, 1);
  end loop;
  return result;
end $$;

-- ---------------------------------------------------------------------
-- 1. Tables
-- ---------------------------------------------------------------------

create table if not exists public.profiles (
  id            uuid primary key references auth.users(id) on delete cascade,
  display_name  text not null default 'Partner',
  pin_hash      text,
  last_seen_at  timestamptz not null default now(),
  created_at    timestamptz not null default now()
);

create table if not exists public.rooms (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique default public.generate_room_code(),
  created_by  uuid not null references public.profiles(id) on delete cascade,
  created_at  timestamptz not null default now()
);

create table if not exists public.room_members (
  room_id    uuid not null references public.rooms(id) on delete cascade,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  joined_at  timestamptz not null default now(),
  primary key (room_id, user_id)
);

create table if not exists public.messages (
  id            uuid primary key default gen_random_uuid(),
  room_id       uuid not null references public.rooms(id) on delete cascade,
  sender_id     uuid not null references public.profiles(id) on delete cascade,
  body          text not null check (char_length(body) between 1 and 4000),
  created_at    timestamptz not null default now(),
  delivered_at  timestamptz,   -- other person's app received it  -> double tick (grey)
  read_at       timestamptz    -- other person opened the chat     -> double tick (blue)
);

-- emoji reaction attached to a message (null = none). Added later with
-- "if not exists" so this whole file can be re-run on an existing project.
alter table public.messages add column if not exists reaction text;

create index if not exists messages_room_created_idx on public.messages (room_id, created_at);

-- ---------------------------------------------------------------------
-- 2. Triggers
-- ---------------------------------------------------------------------

-- 2a. every new auth user gets a profile row automatically
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id) values (new.id) on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- 2b. hard limit: a room can NEVER hold more than 2 members
create or replace function public.enforce_room_capacity()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  n int;
begin
  select count(*) into n from public.room_members where room_id = new.room_id;
  if n >= 2 then
    raise exception 'room_full';
  end if;
  return new;
end $$;

drop trigger if exists room_capacity on public.room_members;
create trigger room_capacity
before insert on public.room_members
for each row execute function public.enforce_room_capacity();

-- 2c. THE DISAPPEARING RULE  (one message at a time)
--     When a new message arrives, ONE older message is deleted silently: the
--     oldest message in the same room written by the OTHER person that has
--     already been seen (read_at is set).
--     - Your own messages never delete each other, so a long message you sent
--       stays on screen when you send a follow-up; it goes when the other
--       person replies.
--     - Deleting one at a time keeps the chat flowing instead of clearing the
--       whole screen at once.
--     - A message nobody has seen yet is never deleted.
create or replace function public.wipe_seen_messages()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.messages
   where id = (
     select m.id
       from public.messages m
      where m.room_id = new.room_id
        and m.id <> new.id
        and m.sender_id <> new.sender_id
        and m.read_at is not null
      order by m.created_at
      limit 1
   );
  return new;
end $$;

drop trigger if exists wipe_seen_on_new_message on public.messages;
create trigger wipe_seen_on_new_message
after insert on public.messages
for each row execute function public.wipe_seen_messages();

-- ---------------------------------------------------------------------
-- 3. Row Level Security helpers
-- ---------------------------------------------------------------------

create or replace function public.is_room_member(p_room uuid)
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.room_members
    where room_id = p_room and user_id = auth.uid()
  );
$$;

-- ---------------------------------------------------------------------
-- 4. RPC functions the app calls
-- ---------------------------------------------------------------------

-- create a room and put me inside it (returns the new room row)
create or replace function public.create_room()
returns public.rooms
language plpgsql
security definer
set search_path = public
as $$
declare
  r public.rooms;
begin
  if auth.uid() is null then
    raise exception 'not_signed_in';
  end if;
  if exists (select 1 from public.room_members where user_id = auth.uid()) then
    raise exception 'already_in_room';
  end if;

  insert into public.rooms (created_by) values (auth.uid()) returning * into r;
  insert into public.room_members (room_id, user_id) values (r.id, auth.uid());
  return r;
end $$;

-- join a room by its 6-character code (returns the room id)
create or replace function public.join_room(p_code text)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room  public.rooms;
  v_count int;
begin
  if auth.uid() is null then
    raise exception 'not_signed_in';
  end if;

  select * into v_room from public.rooms where upper(code) = upper(trim(p_code));
  if v_room.id is null then
    raise exception 'room_not_found';
  end if;

  if exists (
    select 1 from public.room_members
    where room_id = v_room.id and user_id = auth.uid()
  ) then
    return v_room.id;
  end if;

  select count(*) into v_count from public.room_members where room_id = v_room.id;
  if v_count >= 2 then
    raise exception 'room_full';
  end if;

  insert into public.room_members (room_id, user_id) values (v_room.id, auth.uid());
  return v_room.id;
end $$;

-- my room + my partner (name and last seen) in one call
create or replace function public.my_room()
returns table (
  room_id            uuid,
  code               text,
  partner_id         uuid,
  partner_name       text,
  partner_last_seen  timestamptz
)
language sql
security definer
set search_path = public
stable
as $$
  select r.id,
         r.code,
         m2.user_id,
         p.display_name,
         p.last_seen_at
    from public.room_members m1
    join public.rooms r on r.id = m1.room_id
    left join public.room_members m2 on m2.room_id = r.id and m2.user_id <> m1.user_id
    left join public.profiles p on p.id = m2.user_id
   where m1.user_id = auth.uid()
   order by m1.joined_at
   limit 1;
$$;

-- leave the room (the room is removed when its last member leaves)
create or replace function public.leave_room()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room uuid;
begin
  select room_id into v_room from public.room_members where user_id = auth.uid() limit 1;
  if v_room is null then
    return;
  end if;

  delete from public.room_members where room_id = v_room and user_id = auth.uid();

  if not exists (select 1 from public.room_members where room_id = v_room) then
    delete from public.rooms where id = v_room;
  end if;
end $$;

-- attach (or clear) one emoji reaction on a message; only room members can
create or replace function public.set_reaction(p_message uuid, p_emoji text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room uuid;
begin
  select room_id into v_room from public.messages where id = p_message;
  if v_room is null then
    raise exception 'message_not_found';
  end if;
  if not public.is_room_member(v_room) then
    raise exception 'not_a_member';
  end if;

  update public.messages
     set reaction = nullif(trim(coalesce(p_emoji, '')), '')
   where id = p_message;
end $$;

-- manual delete: long-press a message in the app -> Delete
create or replace function public.delete_message(p_message uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_room uuid;
begin
  select room_id into v_room from public.messages where id = p_message;
  if v_room is null then
    return;
  end if;
  if not public.is_room_member(v_room) then
    raise exception 'not_a_member';
  end if;

  delete from public.messages where id = p_message;
end $$;

-- ---------------------------------------------------------------------
-- 5. Row Level Security
-- ---------------------------------------------------------------------

alter table public.profiles     enable row level security;
alter table public.rooms        enable row level security;
alter table public.room_members enable row level security;
alter table public.messages     enable row level security;

-- profiles: you can only read / change your own row.
-- (your partner's name and last-seen come through my_room(), never pin_hash)
drop policy if exists "profiles read own" on public.profiles;
create policy "profiles read own" on public.profiles
  for select to authenticated using (id = auth.uid());

drop policy if exists "profiles insert own" on public.profiles;
create policy "profiles insert own" on public.profiles
  for insert to authenticated with check (id = auth.uid());

drop policy if exists "profiles update own" on public.profiles;
create policy "profiles update own" on public.profiles
  for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- rooms: only members of a room can read it
drop policy if exists "rooms read for members" on public.rooms;
create policy "rooms read for members" on public.rooms
  for select to authenticated using (public.is_room_member(id));

-- room_members: only members of a room can see its member list
drop policy if exists "room_members read for members" on public.room_members;
create policy "room_members read for members" on public.room_members
  for select to authenticated using (public.is_room_member(room_id));

-- messages: members can read and send; members can update ticks
drop policy if exists "messages read for members" on public.messages;
create policy "messages read for members" on public.messages
  for select to authenticated using (public.is_room_member(room_id));

drop policy if exists "messages insert for members" on public.messages;
create policy "messages insert for members" on public.messages
  for insert to authenticated with check (sender_id = auth.uid() and public.is_room_member(room_id));

drop policy if exists "messages update ticks for members" on public.messages;
create policy "messages update ticks for members" on public.messages
  for update to authenticated using (public.is_room_member(room_id)) with check (public.is_room_member(room_id));

-- ---------------------------------------------------------------------
-- 6. Realtime  (live message list + silent deletes)
-- ---------------------------------------------------------------------

alter table public.messages replica identity full;

do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'messages'
  ) then
    alter publication supabase_realtime add table public.messages;
  end if;
end $$;

-- ---------------------------------------------------------------------
-- 7. Execute rights
-- ---------------------------------------------------------------------

grant execute on function public.generate_room_code() to authenticated;
grant execute on function public.is_room_member(uuid) to authenticated;
grant execute on function public.create_room() to authenticated;
grant execute on function public.join_room(text) to authenticated;
grant execute on function public.my_room() to authenticated;
grant execute on function public.leave_room() to authenticated;
grant execute on function public.set_reaction(uuid, text) to authenticated;
grant execute on function public.delete_message(uuid) to authenticated;

-- ---------------------------------------------------------------------
-- 8. Table permissions for the signed-in role
--    Row Level Security decides WHICH ROWS; these grants decide WHICH
--    OPERATIONS. Without them every query fails with
--    "permission denied for table profiles" (code 42501).
-- ---------------------------------------------------------------------

grant usage on schema public to authenticated;

grant select, insert, update, delete on public.profiles     to authenticated;
grant select, insert, update, delete on public.rooms        to authenticated;
grant select, insert, update, delete on public.room_members to authenticated;
grant select, insert, update, delete on public.messages     to authenticated;

-- Done. Check:  Table Editor should show profiles, rooms, room_members, messages.
