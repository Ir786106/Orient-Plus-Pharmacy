begin;
-- Preserve native lineage while allowing provider-independent canonical IDs.
-- External token acceptance and legacy authorization remain unchanged.
create table app_private.native_account_bindings (
    account_id uuid primary key references public.profiles(id) on delete restrict,
    native_user_id uuid not null unique references auth.users(id) on delete restrict,
    bound_at timestamptz not null default now(),
    constraint native_account_same_id check (account_id = native_user_id)
);
alter table app_private.native_account_bindings enable row level security;
revoke all on app_private.native_account_bindings from public, anon, authenticated, service_role;

-- Backfill before removing the old FK, preserving the original deletion protection.
insert into app_private.native_account_bindings(account_id,native_user_id,bound_at)
select p.id,p.id,p.created_at from public.profiles p;
alter table public.profiles drop constraint profiles_id_fkey;
alter table public.profiles alter column id set default gen_random_uuid();

-- Never attach a newly created native user to an existing provider-independent
-- account, even if identifiers collide. The whole auth insert must roll back.
create or replace function app_private.new_profile() returns trigger language plpgsql security definer set search_path='' as $$
begin
    insert into public.profiles(id) values(new.id);
    insert into app_private.native_account_bindings(account_id,native_user_id)
    values(new.id,new.id);
    return new;
end;
$$;
revoke all on function app_private.new_profile() from public,anon,authenticated,service_role;

-- Prevent an independent profile from being assigned native lineage by accident.
-- A native binding can only be created by backfill or the auth signup trigger;
-- there is no client or generic service-role provisioning RPC.
comment on table app_private.native_account_bindings is
    'Retained native lineage and deletion protection. Canonical profile IDs remain stable. No provider switching or automatic linking.';

-- Private post-verification lookup only. This function does NOT verify a JWT,
-- expose a session, authorize a request, or accept externally supplied claims
-- as trusted. A future trusted boundary must supply verified provider evidence
-- and a deployment-specific expected issuer (not a client-controlled value).
create function app_private.lookup_verified_identity(
    p_provider text,p_issuer text,p_subject text,p_expected_issuer text
) returns uuid language plpgsql stable security definer set search_path='' as $$
declare v_id uuid;
begin
    if p_expected_issuer is null or p_issuer is distinct from p_expected_issuer
      or p_subject is null or char_length(p_subject) not between 1 and 128
      or p_subject ~ '^[[:space:]]|[[:space:]]$|[[:cntrl:]]' then
        return null;
    end if;
    if p_provider = 'supabase' and p_issuer in (
        'https://feehndzwsyiqycbyzuix.supabase.co/auth/v1',
        'http://127.0.0.1:54321/auth/v1'
    ) then
        -- Text comparison avoids coercing an opaque subject to UUID.
        select b.account_id into v_id
        from app_private.native_account_bindings b
        join auth.users u on u.id=b.native_user_id
        where b.native_user_id::text collate "C" = p_subject collate "C"
          and (u.banned_until is null or u.banned_until <= now())
          and not exists (
            select 1 from app_private.provider_identities i
            where i.provider='supabase' and i.issuer=p_issuer
              and i.subject=p_subject and i.revoked_at is not null
          );
    elsif p_provider = 'firebase'
      and p_issuer = 'https://securetoken.google.com/orient-plus-pharmacy' then
        select i.account_id into v_id from app_private.provider_identities i
        where i.provider=p_provider and i.issuer=p_issuer and i.subject=p_subject
          and i.revoked_at is null;
    end if;
    return v_id;
end;
$$;
revoke all on function app_private.lookup_verified_identity(text,text,text,text) from public,anon,authenticated,service_role;
comment on function app_private.lookup_verified_identity(text,text,text,text) is
    'Internal post-verification lookup only; caller must already verify token and environment. Not wired to authorization, login or external provisioning.';
commit;
