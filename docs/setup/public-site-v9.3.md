# V9.3 public website, OAuth and Hosting handoff

The existing Flutter app remains the sole native/connected application. The static public shell in apps/public_site is a separate informational surface, no additional framework, auth SDK or backend. It builds 15 routes in both English and Urdu (30 HTML files), isolated under ignored dist/public-site. It has no contact or credential forms, no remote scripts, search only within local category cards, original approved repository logo, responsive layout, noindex and robots exclusion. Draft policies require owner/legal review, including translation review. No production sitemap or canonical domain is asserted until ownership and indexability are confirmed.

## Local review

From repository root:

    node apps/public_site/build.mjs
    node --test scripts/public_site.test.mjs
    node apps/public_site/preview.mjs

Use http://127.0.0.1:7357/ in the authorized local browser. This is an informational preview origin, NOT a registered OAuth callback. Ctrl+C stops the server. The managed shell denied loopback HTTP requests; do not bypass isolation. Local route generation and link verification are separate from actual browser/HTTPS checks.

## Owner review and hosted deployment gate

Approve privacy, terms, deletion, prescription, delivery and refund drafts (actual legal entity, data controller/contact, applicable retention, ordering and return rules, geography and service costs). No invented licenses, address, fees, retention dates or guarantees. The public website is not clinical advice and no clinical information is collected. Do not use the draft policies as final binding policy.

Firebase Hosting config contains ONLY hosting with isolated dist/public-site, trailing slash directory URLs, CSP blocking external resources, network and forms; unmatched routes use 404, no generic SPA rewrite. Existing Flutter web output remains separate, not deployed to this site. No Firebase client configs or SDK keys in generated files. Before deploying, from authenticated owner shell inspect current hosting sites, existing deployments, and confirm the selected site and preview channel. No live deployment performed.

    firebase hosting:sites:list --project orient-plus-pharmacy
    firebase hosting:channel:deploy orient-public-review --project orient-plus-pharmacy

Do not deploy live until owner policy approval, target verification, preview and actual HTTPS route review. Expected default site orient-plus-pharmacy.web.app is NOT verified live. Classic Firebase Hosting config only; no Firestore, Functions, App Hosting, or billing changes. Verify domain ownership/eligibility for Google consent screen before using URLs.

## Google OAuth

Live console showed correct project, signed-in authorized owner email, External and Testing, 0 test users. Add-user control did not open a dialog under managed UI automation. No cloud changes were verified. Owner may add their approved email in Audience > Add users > Save. Use Branding with actual authorized public business name and support/developer email; only use confirmed HTTPS homepage, privacy and terms links. Data Access must use minimum openid/email/profile; inspect actual scopes first. Clients: inspect and reuse compatible Web client, don't create duplicates. Supabase dashboard callback is https://feehndzwsyiqycbyzuix.supabase.co/auth/v1/callback. Authorized JavaScript origin is the actual origin only, if needed, not callback path. Supabase application redirect allowlist is separate: exact supported verified platform URLs only; no wildcard. No new client or private secret obtained or exposed. Secret entry must be directly by owner in authorized Supabase dashboard. Skip nonce checks/allow missing email OFF. Keep Google provider disabled until all canonical auth/RLS/RPC/storage gates pass, and don't enable hosted third-party Firebase Auth. No live account linking/MFA claims.

References: https://firebase.google.com/docs/hosting/full-config ; https://support.google.com/cloud/answer/13807376 ; https://support.google.com/cloud/answer/13806988 ; https://supabase.com/docs/guides/auth/redirect-urls .
