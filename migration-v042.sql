-- COORDO Flow V0.4.2 : à appliquer une fois dans Supabase SQL Editor.
-- Non destructif : conserve les documents, membres, fichiers et les anciennes salles Live.
begin;
create table if not exists public.flow_shared_live (
  singleton boolean primary key default true check(singleton),
  room_id text not null check(room_id ~ '^[a-f0-9]{32}$'),
  owner_id uuid not null references auth.users(id) on delete cascade,
  device_id text not null check(device_id ~ '^[a-f0-9]{32}$'),
  state jsonb not null,
  expires_at timestamptz not null default now()+interval '12 hours'
);
alter table public.flow_shared_live enable row level security;
revoke all on public.flow_shared_live from anon, authenticated;

create or replace function public.flow_shared_start(room_id text, device_id text, room_state jsonb, public_state jsonb)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare existing public.flow_shared_live%rowtype;
begin
 if not public.flow_is_member() or room_id !~ '^[a-f0-9]{32}$' or device_id !~ '^[a-f0-9]{32}$'
   or room_state->>'id' is distinct from room_id or public_state->>'id' is distinct from room_id
   or jsonb_typeof(room_state->'items') is distinct from 'array' or octet_length(room_state::text)>1000000
   or not coalesce((room_state->>'rev') ~ '^[0-9]+$',false) then raise exception 'Invalid shared session'; end if;
 -- Serializes creation and closure even when no active row exists.
 perform pg_advisory_xact_lock(421042);
 select * into existing from public.flow_shared_live where singleton for update;
 if found and existing.expires_at>now() then
  if existing.room_id=flow_shared_start.room_id and existing.owner_id=auth.uid() and existing.device_id=flow_shared_start.device_id then
   return jsonb_build_object('state',existing.state,'is_operator',true,'server_ms',extract(epoch from clock_timestamp())*1000);
  end if;
  raise exception 'Une regie est deja active';
 end if;
 perform public.flow_live_publish(room_id,public_state);
 insert into public.flow_shared_live(singleton,room_id,owner_id,device_id,state,expires_at)
 values(true,room_id,auth.uid(),device_id,room_state,now()+interval '12 hours')
 on conflict(singleton) do update set room_id=excluded.room_id,owner_id=excluded.owner_id,device_id=excluded.device_id,state=excluded.state,expires_at=excluded.expires_at;
 return jsonb_build_object('state',room_state,'is_operator',true,'server_ms',extract(epoch from clock_timestamp())*1000);
end; $$;

create or replace function public.flow_shared_publish(room_id text, device_id text, room_state jsonb, public_state jsonb)
returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare existing public.flow_shared_live%rowtype;
begin
 if not public.flow_is_member() or room_state->>'id' is distinct from room_id or public_state->>'id' is distinct from room_id
  or jsonb_typeof(room_state->'items') is distinct from 'array' or octet_length(room_state::text)>1000000
  or not coalesce((room_state->>'rev') ~ '^[0-9]+$',false) then raise exception 'Invalid shared state'; end if;
 select * into existing from public.flow_shared_live where singleton for update;
 if not found or existing.expires_at<=now() or existing.room_id is distinct from room_id or existing.owner_id is distinct from auth.uid() or existing.device_id is distinct from device_id then raise exception 'Regie fermee ou autre operateur'; end if;
 if (room_state->>'rev')::bigint < (existing.state->>'rev')::bigint then raise exception 'Revision Live obsolete'; end if;
 if (room_state->>'rev')::bigint = (existing.state->>'rev')::bigint and room_state is distinct from existing.state then raise exception 'Conflit de revision Live'; end if;
 perform public.flow_live_publish(room_id,public_state);
 update public.flow_shared_live set state=room_state,expires_at=now()+interval '12 hours' where singleton;
end; $$;

create or replace function public.flow_shared_read(device_id text)
returns jsonb language plpgsql stable security definer set search_path=public,pg_temp as $$
begin
 if not public.flow_is_member() then raise exception 'Membre requis'; end if;
 return (select jsonb_build_object('state',s.state,'is_operator',s.owner_id=auth.uid() and s.device_id=flow_shared_read.device_id,'server_ms',extract(epoch from statement_timestamp())*1000)
 from public.flow_shared_live s where singleton and s.expires_at>now());
end; $$;

create or replace function public.flow_shared_close(room_id text, device_id text)
returns void language plpgsql security definer set search_path=public,pg_temp as $$
declare existing public.flow_shared_live%rowtype;
begin
 if not public.flow_is_member() then raise exception 'Membre requis'; end if;
 perform pg_advisory_xact_lock(421042);
 select * into existing from public.flow_shared_live where singleton for update;
 if not found or existing.room_id is distinct from room_id or existing.owner_id is distinct from auth.uid() or existing.device_id is distinct from device_id then raise exception 'Regie fermee ou autre operateur'; end if;
 perform public.flow_live_close(room_id);
 delete from public.flow_shared_live where singleton;
end; $$;

-- The anonymous capability link only returns the existing minimal public snapshot.
create or replace function public.flow_live_read_timed(room_id text)
returns jsonb language sql stable security definer set search_path=public,pg_temp as $$
 select jsonb_build_object('state',public.flow_live_read(room_id),'server_ms',extract(epoch from statement_timestamp())*1000); $$;
revoke all on function public.flow_shared_start(text,text,jsonb,jsonb), public.flow_shared_publish(text,text,jsonb,jsonb), public.flow_shared_read(text), public.flow_shared_close(text,text), public.flow_live_read_timed(text) from public;
grant execute on function public.flow_shared_start(text,text,jsonb,jsonb), public.flow_shared_publish(text,text,jsonb,jsonb), public.flow_shared_read(text), public.flow_shared_close(text,text) to authenticated;
grant execute on function public.flow_live_read_timed(text) to anon,authenticated;
commit;
