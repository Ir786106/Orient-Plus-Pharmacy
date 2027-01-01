begin;
-- Inert registry: no client policies, token acceptance, provisioning or linking.
-- Existing profile identifiers and native authorization are unchanged.
create table app_private.provider_identities (
    provider text collate "C" not null,
    issuer text collate "C" not null,
    subject text collate "C" not null,
    account_id uuid not null references public.profiles(id) on delete restrict,
    verified_at timestamptz not null,
    revoked_at timestamptz,
    primary key (provider, issuer, subject),
    unique (account_id, provider, issuer),
    constraint provider_identity_issuer check (
        (provider = 'firebase' and issuer = 'https://securetoken.google.com/orient-plus-pharmacy')
        or (provider = 'supabase' and issuer in (
            'https://feehndzwsyiqycbyzuix.supabase.co/auth/v1',
            'http://127.0.0.1:54321/auth/v1'
        ) and subject = account_id::text)
    ),
    constraint provider_identity_subject check (
        char_length(subject) between 1 and 128
        and subject !~ '^[[:space:]]|[[:space:]]$|[[:cntrl:]]'
    ),
    constraint provider_identity_revocation check (
        revoked_at is null or revoked_at >= verified_at
    )
);
alter table app_private.provider_identities enable row level security;
revoke all on app_private.provider_identities from public, anon, authenticated, service_role;
comment on table app_private.provider_identities is
    'Phase 8A registry only; no automatic email matching or external JWT authorization. Trusted provisioning and runtime issuer isolation remain pending.';
commit;
