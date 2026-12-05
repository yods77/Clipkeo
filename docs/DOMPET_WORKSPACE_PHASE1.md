# Dompet-inspired Admin workspace — phase 1

Base: 7552549, branch feat/website-ui-ux-v2. Based on the owner's uploaded Dompet dashboard preview: persistent left rail, compact colored KPI tiles, card overview/donut, transaction chart and activity panels. Original Clipkeo logo retained. The implementation uses original CSS and Blade, not extracted third-party fonts, images or design source assets.

- Opt-in only for admin.dashboard: sidebar, topbar, mobile drawer, theme preference stored locally; shared components are reusable but other routes retain legacy layout.
- Existing routes, authorization, forms, CSRF, confirmation, modal IDs and controller data preserved. No fabricated time series or growth metrics; donut derives from existing wallet/escrow totals, chart remains all-history by transaction type.
- Notifications retain existing links with at most 10 unread items and a separate count.
- Next: authenticated visual acceptance (desktop/mobile, both themes), then migrate Admin operational pages, Publisher and Clipper separately.
- No production release, no database modifications, no merge to main. Blade compile CI and Vercel preview required. 
