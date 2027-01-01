# Open UI reference research (2027-01-01)

Repository: https://github.com/21ar/open-ui
Gallery: https://openui.lol/

Retrieved the repository README, AI.md, guides/index.json, browse/tags.md,
APPS.md and LICENSE. The repository license is MIT; third-party app recordings,
trademarks and imagery are not assumed to be licensed for redistribution.
No external app artwork, interface code or media has been imported.

Guide-level findings:

| Reference | Original interaction intent | Orient Plus adaptation |
|---|---|---|
| [1920758992](https://github.com/21ar/open-ui/blob/main/guides/references/1920758992/DESIGN.md) | Draw attention to search without rearranging surrounding content | Stable pharmacy search layout with accessible focus and optional subtle brand accent; no perpetual motion required |
| [1316930259](https://github.com/21ar/open-ui/blob/main/guides/references/1316930259/DESIGN.md) | Present transaction detail over unchanged context | Original responsive receipt/payment detail panel; accessible dismissal and restore opener focus; read-only server-derived state |
| [1641945550](https://github.com/21ar/open-ui/blob/main/guides/references/1641945550/DESIGN.md) | Maintain selected onboarding page and independently accessible CTA | Original short customer onboarding with keyboard buttons, skip and reduced motion; no character or proprietary branding |

These are guide-level references only. Recording frames and current gallery
rendering have not been visually inspected; do not claim reference-driven UI
implementation or visual verification yet. Implement using existing Flutter
design-system tokens and only our own assets, after backend and UI runtime gates.
