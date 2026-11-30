# Campaign Marketplace Clipkeo — UI/UX Specification v1

**Status:** Design direction approved; initial Campaign screen implementation committed; local validation pending  
**Date:** 2026-11-30  
**Target:** Android application for Clipper users only  
**Branch:** feat/android-ui-ux-refresh

## 1. Approved design decisions

The project owner approved these decisions:

- Benchmark approach: combine TryBuzzer's information hierarchy and clear campaign workflow with TernakKlip's modern, premium presentation.
- Clipkeo identity: retain charcoal/black surfaces and the existing lime accent (#C8FF00).
- Campaign layout: hybrid layout — one full-width latest-campaign hero followed by a two-column compact campaign grid.
- Visual treatment: dark premium with restrained glass effects; do not apply blur/glass to every surface.
- Card action: “Lihat Detail”. The action to take/claim a mission remains on the campaign detail screen.
- Navigation: floating bottom navigation. Preserve existing page destinations and selected-index behavior.
- Scope: campaign marketplace first. Admin/Publisher remain website-only.

## 2. Visual design tokens

| Token | Value | Use |
|---|---|---|
| Background | #0D0D0F | Campaign page background |
| Surface | #17181C | Main cards and panels |
| Surface elevated | #202126 | Search field, chips, secondary panels |
| Brand lime | #C8FF00 | Primary action, active state, progress |
| Primary text | #F5F7FA | Main headings and important values |
| Secondary text | #A7ADB7 | Supporting labels |
| Muted text | #737982 | Hints and metadata |
| Border | rgba(255,255,255,0.08) | Subtle card boundaries |
| Success | #4ADE80 | Positive status only |
| Warning | #FBBF24 | Pending/attention status only |
| Error | #F87171 | Error/rejected state only |
| Info | #60A5FA | Informational state only |

Typography: keep the existing Poppins family declared in pubspec.yaml. Use clear type hierarchy rather than oversized labels. Use consistent spacing (8/12/16/20/24 dp), card radius 16–20 dp, and touch targets at least 48 dp.

## 3. Page information architecture

Top-to-bottom order:

1. Header: title “Campaign” and short supporting line, e.g. “Temukan campaign yang sesuai dan mulai berkarya.”
2. Search field: placeholder “Cari campaign...” because the currently inspected API search filters title and description; do not promise brand search until the backend query includes publisher/company name.
3. Dynamic category chips: existing category list from GET /api/categories, horizontal scrolling, with “Semua” selected by default.
4. Latest-campaign hero: one wide card for the first item in the current API result set, which is ordered newest-first by the inspected BountyController index. Label it “Campaign Terbaru”, not “Featured” or “Pilihan Editor”, because no is_featured field exists in the inspected API/model.
5. Section heading “Campaign lainnya” followed by a two-column grid for the remaining campaigns.
6. Floating bottom navigation, with enough scroll padding so the last card is not hidden.

When a category or search filter is active, keep the hero as the first matching result and show the rest in the grid. If product testing shows this consumes too much space for short search results, an implementation may hide the hero for active search while keeping all matches in the grid; preserve result ordering.

## 4. Hero card

- Full content width with a campaign image using a wide aspect ratio (approximately 16:9 or 2:1).
- Use a subtle bottom gradient over the image only where text overlays the image.
- Display category and platform badges, campaign title, and publisher/company name.
- Below the image, show the reward summary, minimum views/claim requirement, and remaining-budget indicator.
- Primary action: “Lihat Detail”.
- The full card can be tappable, but provide a clear accessible action affordance.
- Do not invent a featured flag or editorial ranking. The first result is “latest” because the inspected API sorts by created_at descending.

## 5. Two-column campaign cards

Each regular card contains:

1. Campaign thumbnail (consistent aspect ratio, clipped to rounded corners).
2. Category badge.
3. Campaign title (up to two lines with ellipsis).
4. Publisher/company name.
5. Platform icon/badge(s).
6. Accurate reward summary based on distribution strategy.
7. Minimum views/claim requirement when known.
8. Remaining budget and a subtle progress bar when total budget is valid.
9. Tap action opens the existing JobDetailScreen.

Use one column on unusually narrow logical screen widths where two cards would become cramped; use two columns on normal phones. Keep card heights and content alignment consistent. Use cached image loading with a placeholder and an error fallback; campaign image failure must not break the card.

## 6. Accurate reward and budget presentation — critical

The inspected Bounty model describes reward_amount as the campaign's total maximum budget, not the payout for one video. Therefore:

- Never label reward_amount as “Reward per video”.
- remaining_budget is the available campaign budget.
- If distribution_strategy is cpm and rate_per_view is present, display the actual rate as “Rp X / view”; show min_views as the minimum claim/views requirement when available.
- If distribution_strategy is performance_tiered and rules.tiers contains target_views and reward, derive a display summary from those actual tiers (e.g. highest tier reward as “Hingga Rp X”, plus the lowest target threshold if useful).
- If tier data is absent, malformed, or unsupported, show “Lihat skema reward di detail”; do not fabricate an amount.
- Show remaining_budget as “Budget tersisa”. Show remaining/total progress only when both values are valid and total budget is greater than zero.
- The detail screen remains the authoritative place for the complete reward table and rules.

## 7. Existing API/data contract to preserve

The inspected mobile screen calls GET /api/campaigns with category and search query parameters and GET /api/categories.

The inspected Api/BountyController index returns an envelope containing data and meta (current_page, last_page, total). Each campaign record includes:
- id
- title
- category
- image_url
- reward_amount
- remaining_budget
- platform
- distribution_strategy
- min_views
- company_name
- deadline_at
- required_mentions
- required_hashtags
- rules
- rate_per_view

The inspected index query returns active campaigns ordered by created_at descending and paginated at 10 records per page. Preserve the response contract and existing detail navigation. The mobile screen currently parses data but does not consume pagination metadata; pagination/lazy loading may be added using the existing meta and page query parameter without requiring a new endpoint.

Important source-audit note: routes/api.php contains more than one GET /campaigns declaration (a closure and a BountyController route). Before implementation/testing, verify the effective route with php artisan route:list --path=campaigns and confirm the app receives the expected data shape. Do not silently change backend behavior as part of a visual-only refactor.

Search currently matches title and description in the inspected BountyController index. Do not claim that search supports publisher/brand names unless backend behavior is deliberately extended and separately tested.

## 8. Floating bottom navigation

Replace the current BottomAppBar plus centered search FAB presentation with a single floating pill navigation while preserving current page indexes and destinations:

- Beranda → index 0
- Dompet → index 1
- Campaign → index 2
- Submissions → index 3
- Profil → index 4

Visual treatment:
- Dark translucent charcoal surface, subtle blur, thin border, soft elevation.
- Campaign is the active destination on the campaign page; use lime for active icon/label.
- Keep all other icons/labels muted.
- Maintain safe-area padding and at least 48 dp touch targets.
- Navigation must not cover scroll content or trigger bottom overflow on different Android screen sizes.
- Preserve existing routes and page state behavior; do not add Admin/Publisher destinations.

## 9. Interaction and state requirements

- Search: retain debounce behavior; construct query parameters safely (URI queryParameters) so spaces and special characters are encoded.
- Category chips: use existing dynamic categories and selected state.
- Refresh: provide pull-to-refresh without losing selected category/search.
- Loading: use dark shimmer/skeleton placeholders; avoid blank white or black gaps.
- Empty result: explain no matching campaign and provide a clear reset-filter action.
- Network/API error: show a distinct error state and retry; do not mislabel connection errors as “campaign not found”.
- Image error: use a branded neutral placeholder.
- Navigation: tapping a card opens existing JobDetailScreen with the original campaign map; detail's existing “Ambil Misi” and source-material actions remain unchanged.
- Animations: short, restrained transitions; avoid long stagger delays for many cards.
- Remove or guard verbose response-body debug logging before release builds.

## 10. Implementation boundaries

In scope:
- SearchCampaignScreen layout and campaign card components.
- Reusable campaign visual components/design tokens if useful.
- MainScreen floating navigation component/presentation.
- Loading, empty, error, refresh and image-placeholder states.
- Client-side parsing/display helpers for the existing campaign fields.
- Pagination UI using existing meta if included in the implementation.

Out of scope:
- Changing campaign business rules, reward calculations, budget accounting, status rules, submission workflow, authentication, FCM, wallet, or withdrawal.
- Adding TikTok/Instagram/YouTube OAuth, provider video picker, or social-token storage. TikTok onboarding remains paused pending company documents.
- Admin/Publisher functionality in the Android app.
- Adding backend fields such as is_featured unless separately proposed, approved, and implemented with tests.

## 11. Suggested Flutter implementation structure

- Keep API/state responsibilities in SearchCampaignScreen initially to minimize risk; extract reusable widgets only when they reduce duplication.
- Consider a small pure helper for parsing reward summaries and tier data, with unit tests for CPM, valid tiered rules, missing rules, and malformed JSON.
- Use CachedNetworkImage (already listed in pubspec dependencies) for thumbnails, placeholders, and error handling.
- Use existing Poppins font, ScreenUtil conventions, and existing route animation where appropriate.
- Use Slivers or a single scrollable layout to avoid nested-scroll and RenderFlex overflow.
- Keep the current campaign map intact when opening JobDetailScreen.

## 12. Acceptance criteria

- Campaign page consistently uses the approved dark premium/lime design.
- Hero is explicitly “Campaign Terbaru” and does not imply an unsupported admin-featured flag.
- Grid uses two columns on normal phone widths and degrades gracefully on narrow widths.
- Reward labels accurately distinguish CPM rate, tiered reward, total budget, and remaining budget.
- Search/category filters continue to work against the current API.
- Pagination does not duplicate or skip campaigns if implemented.
- Loading, empty, network-error, image-error and refresh states are visually complete.
- Card tap opens the correct campaign detail and existing “Ambil Misi” flow remains intact.
- Floating navigation preserves Beranda, Dompet, Campaign, Submissions and Profil destinations.
- No overflow warnings on the target Android device and at least one narrower emulator/device size.
- flutter analyze passes; relevant widget/unit tests pass; debug APK builds and is smoke-tested through wireless ADB.
- No backend/business logic regression.

## 13. Implementation sequence

1. Check local branch and working tree; preserve any user changes.
2. Verify effective GET /api/campaigns route and actual response JSON.
3. Implement design tokens and campaign page structure.
4. Implement hero and grid cards with accurate reward summaries.
5. Implement search/category interactions and loading/empty/error/refresh states.
6. Implement floating navigation while preserving route indexes.
7. Run formatter, flutter analyze, tests and APK build.
8. Install via wireless ADB and inspect screenshots on the physical Android device.
9. Fix visual issues; only then prepare a commit for owner review.

**Implementation status:** Campaign screen initial implementation and the floating bottom navigation overflow fix are committed on `feat/android-ui-ux-refresh` (latest code commit `fad5e0dc2fa7f09e655b173d34e9033beade8423`). The bottom navigation height and item layout were adjusted to address the 7-pixel overflow reported on the OPPO screenshot. Local formatter/analyzer, APK build, and wireless-device validation for this navigation fix remain pending. No API, database, or business logic was changed.
