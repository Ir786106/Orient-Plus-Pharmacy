# V8 public experience checkpoint — 0.7.2 candidate

## Design decisions
The four supplied inspiration references describe pharmacy ecommerce, illustrated split-screen authentication, delivery onboarding and healthcare product browsing. Adapted only abstract principles: spacious white/mint surfaces, a responsive split composition, visible steps and a clear primary action. The reference image records were available with OCR/metadata but not rendered pixels in this execution; no claim of pixel-level analysis. Original Flutter CustomPainter medical scenes are drawn from primitives and no reference photographs, artwork or logos are copied. Open UI guide 0327 was consulted for synchronized carousel illustration, text and action; use reduced-motion preference and short transitions rather than copying its artwork.

- Shared palette: primary #087F5B, mint #E9F8F1, navy #102638, medical #0E7490, surface/background #F6F9F8. Preserve original brand mark and existing dark theme. Platform fonts remain; licensed Plus Jakarta Sans, Inter and Noto Sans Arabic bundling pending.
- Public journey: real startup preference read with loading state, native first-run onboarding, web landing, four swipeable pages, back/next/skip/login, Urdu onboarding copy and RTL, reduced motion and saved completion flag. Only a non-sensitive boolean is stored.
- Auth: responsive login, signup preview and recovery form. Existing opt-in Supabase AuthGateway handles actual email sign-in/reset requests; server scope resolver remains authoritative. No demo fallback, no role self-assignment, no external provider activation or canonical linking. Signup validates but cannot create accounts; Google is disabled with explanation. Preview disallows real private data. Production terms, account linking, verification and new-password callbacks are not implemented.
- Public landing: isolated from protected workspaces; synthetic catalogue reads existing fixture repository, search/category filters, details dialogs, explicit customer/staff demo entry, FAQ and clinical/payment limitations. No live prices, checkout, uploads, contact details, screenshots or public download links invented. Direct marketing route URLs, full RTL and production contact/policy content remain pending.

## Acceptance
New widget tests cover onboarding navigation/persistence, Urdu direction, 320/390/768/1024/1440/1920 landing widths, sample search, mocked auth/reset and registration validation. Existing role routing and cart tests use the new explicit demo picker. Actual test status is tracked in PROJECT_STATUS and CI. Manual screenshot capture, fonts, full platform accessibility and visual testing are pending, not claimed.

Design reference: https://github.com/21ar/open-ui/blob/main/guides/shots/0327/DESIGN.md (interaction principles only).

## V8.1 service information
The public landing includes a responsive delivery lifecycle illustration and six payment capability cards. Status is conveyed with text, not color alone. No cards perform transactions and no service-area claims are made. The navigation menu jumps to the section. Existing responsive tests assert the capability labels; actual rendering awaits Flutter verification.
