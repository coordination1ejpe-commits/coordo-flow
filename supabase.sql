-- Exécuter dans le SQL Editor Supabase. Créer d'abord les comptes dans Authentication > Users.
create table if not exists public.flow_members (user_id uuid primary key references auth.users(id) on delete cascade);
create table if not exists public.flow_documents (id text primary key check (id = 'main'), revision integer not null check (revision > 0), payload jsonb not null);
create table if not exists public.flow_files (id text primary key, name text not null, size bigint not null check (size <= 10485760), path text not null unique, created_at timestamptz not null default now());
alter table public.flow_members enable row level security;
alter table public.flow_documents enable row level security;
alter table public.flow_files enable row level security;
create or replace function public.flow_is_member() returns boolean language sql stable security definer set search_path = public, pg_temp as $$ select exists(select 1 from public.flow_members where user_id=auth.uid()); $$;
revoke all on function public.flow_is_member() from public;
grant execute on function public.flow_is_member() to authenticated;
revoke all on public.flow_members from anon, authenticated;
revoke all on public.flow_documents from anon;
revoke all on public.flow_files from anon;
grant select,insert,update on public.flow_documents to authenticated;
grant select,insert on public.flow_files to authenticated;
drop policy if exists flow_doc_read on public.flow_documents;
create policy flow_doc_read on public.flow_documents for select to authenticated using (public.flow_is_member());
drop policy if exists flow_doc_insert on public.flow_documents;
create policy flow_doc_insert on public.flow_documents for insert to authenticated with check (public.flow_is_member());
drop policy if exists flow_doc_update on public.flow_documents;
create policy flow_doc_update on public.flow_documents for update to authenticated using (public.flow_is_member()) with check (public.flow_is_member());
drop policy if exists flow_file_read on public.flow_files;
create policy flow_file_read on public.flow_files for select to authenticated using (public.flow_is_member());
drop policy if exists flow_file_insert on public.flow_files;
create policy flow_file_insert on public.flow_files for insert to authenticated with check (public.flow_is_member());
insert into storage.buckets(id,name,public,file_size_limit,allowed_mime_types) values ('flow-pdfs','flow-pdfs',false,10485760,array['application/pdf']) on conflict (id) do update set public=false,file_size_limit=10485760,allowed_mime_types=array['application/pdf'];
drop policy if exists flow_storage_read on storage.objects;
create policy flow_storage_read on storage.objects for select to authenticated using (bucket_id='flow-pdfs' and public.flow_is_member());
drop policy if exists flow_storage_insert on storage.objects;
create policy flow_storage_insert on storage.objects for insert to authenticated with check (bucket_id='flow-pdfs' and public.flow_is_member());
-- Ajouter chacun des 5 UUID des comptes utilisateurs, depuis le SQL Editor :
-- insert into public.flow_members(user_id) values ('UUID-DU-MEMBRE') on conflict do nothing;

-- V0.3: capability link (128-bit random room ID), no anonymous table access.
create table if not exists public.flow_live_rooms (
 id text primary key check (id ~ '^[a-f0-9]{32}$'),
 owner_id uuid not null references auth.users(id) on delete cascade,
 state jsonb not null,
 expires_at timestamptz not null default now() + interval '12 hours'
);
alter table public.flow_live_rooms enable row level security;
revoke all on public.flow_live_rooms from anon, authenticated;
create or replace function public.flow_live_publish(room_id text, room_state jsonb)
returns void language plpgsql security definer set search_path=public,pg_temp as $$
begin
 if not public.flow_is_member() or room_id !~ '^[a-f0-9]{32}$' or octet_length(room_state::text)>16000 or room_state->>'id' is distinct from room_id then raise exception 'Invalid live session'; end if;
 insert into public.flow_live_rooms(id,owner_id,state,expires_at) values(room_id,auth.uid(),room_state,now()+interval '12 hours')
 on conflict(id) do update set state=excluded.state,expires_at=excluded.expires_at where flow_live_rooms.owner_id=auth.uid();
 if not found then raise exception 'Room belongs to another operator'; end if;
end; $$;
create or replace function public.flow_live_read(room_id text)
returns jsonb language sql stable security definer set search_path=public,pg_temp as $$
 select state from public.flow_live_rooms where id=room_id and expires_at>now() and room_id ~ '^[a-f0-9]{32}$'; $$;
create or replace function public.flow_live_close(room_id text)
returns void language sql security definer set search_path=public,pg_temp as $$
 delete from public.flow_live_rooms where id=room_id and owner_id=auth.uid() and public.flow_is_member(); $$;
revoke all on function public.flow_live_publish(text,jsonb), public.flow_live_read(text), public.flow_live_close(text) from public;
grant execute on function public.flow_live_publish(text,jsonb), public.flow_live_close(text) to authenticated;
grant execute on function public.flow_live_read(text) to anon,authenticated;
