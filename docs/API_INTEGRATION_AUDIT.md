# Clipkeo Android ↔ Laravel API Integration Audit
Date: 2026-12-04

## Scope and branches

- Android source branch: \`fix/android-api-connectivity\`
- Backend/API source branch: \`fix/api-user-payment-methods\`
- Production baseline: \`fix/admin-dashboard-db-timeout\`
- No changes were made to \`main\`; no merge has been performed.

## Base URL

Android now defaults to the deployed HTTPS website/API:

- API: \`https://clipkeo-demo.vercel.app/api\`
- Website/storage: \`https://clipkeo-demo.vercel.app\`

For local development, override at build time:

- \`--dart-define=CLIPKEO_API_BASE_URL=http://192.168.18.3:8000/api\`
- \`--dart-define=CLIPKEO_WEB_BASE_URL=http://192.168.18.3:8000\`

Do not edit a developer LAN IP into the production default.

## Mobile endpoint inventory

| Android feature | HTTP endpoint | Laravel handler |
|---|---|---|
| Login | POST \`/login\` | \`Api\AuthController@login\` |
| Registration | POST \`/register\` | \`Api\AuthController@register\` |
| Google login | POST \`/login-google\` | \`Api\AuthController@googleLogin\` |
| Forgot/reset password | POST \`/forgot-password\`, \`/reset-password\` | \`PasswordResetController\` |
| Logout | POST \`/logout\` | \`Api\AuthController@logout\` |
| User/profile | GET \`/user\` | \`Api\ProfileController@index\` |
| Update profile | POST \`/profile/update\` | \`Api\ProfileController@update\` |
| Update avatar | POST \`/profile/update-avatar\` | \`Api\ProfileController@updateAvatar\` |
| Dashboard | GET \`/dashboard\` | \`Api\DashboardController@index\` |
| Active missions | GET \`/my-active-missions\` | \`Api\BountyController@myActiveMissions\` |
| Campaign list | GET \`/campaigns\` | \`Api\BountyController@index\` |
| Campaign categories | GET \`/categories\` | \`Api\BountyController@getCategories\` |
| Campaign detail | GET \`/campaigns/{id}\` | \`Api\BountyController@show\` |
| Submit campaign | POST \`/campaigns/{id}/submit\` | Authenticated API route closure |
| My social accounts | GET \`/my-social-accounts\` | Authenticated API route closure |
| My submissions | GET \`/my-submissions\` | Authenticated API route closure |
| Leaderboard | GET \`/leaderboard\` | \`Api\LeaderboardController@index\` |
| Notifications | GET \`/notifications\` | Authenticated API route closure |
| Mark notification read | POST \`/notifications/{id}/read\` | Authenticated API route closure |
| Wallet dashboard | GET \`/wallet/dashboard\` | Authenticated API route closure |
| PIN status/setup/validation | GET \`/wallet/check-pin\`, POST \`/wallet/setup-pin\`, POST \`/wallet/validate-pin\` | Wallet/Profile controllers |
| Payout methods | GET \`/payout-methods\` | \`Api\PayoutMethodController@index\` |
| Withdrawal | POST \`/wallet/withdraw\` | \`Api\WalletController@withdraw\` |
| Withdrawal detail | GET \`/wallet/withdrawals/{id}\` | Authenticated API route closure |
| FCM token | POST \`/update-fcm-token\` | \`Api\AuthController@updateFcmToken\` |

## Confirmed integration defects and code changes

### 1. Payout method lookup

Before:
- Android called \`GET /payout-methods\` with a Sanctum bearer token and no \`user_id\` query parameter.
- The production-branch API controller required \`user_id\` in the URL and queried \`payout_methods\`.
- The owner reports the existing bank records are in \`user_payment_methods\`.
- Withdrawal validation also checked \`payout_methods\`.

Changed on \`fix/api-user-payment-methods\`:
- API route requires \`auth:sanctum\`.
- API controller resolves the owner from \`$request->user()\`.
- \`PayoutMethod\` explicitly maps to \`user_payment_methods\`.
- API and web withdrawal validation use \`user_payment_methods\`.
- Web withdrawal verifies that the selected method belongs to the authenticated user.
- Added feature tests for user isolation, wallet response, and foreign-bank rejection.

**Deployment gate:** verify the real \`user_payment_methods\` columns and the \`withdrawal_requests.payout_method_id\` foreign-key target before deploying. Existing repository migrations contain historical references to \`user_payout_methods\` and \`payout_methods\`, so do not run schema migrations blindly.

### 2. Withdrawal PIN

- Android sends the PIN in the withdrawal request.
- The API now verifies the PIN server-side before debiting the wallet.
- The withdrawal route is rate-limited.

**Still pending:** the Android client persists an idempotency key, but the current production-baseline API does not yet enforce it server-side. The newer ledger/idempotency implementation requires confirming the production \`withdrawal_requests\` and \`transactions\` schema before it can safely be ported.

### 3. Campaign submission

Before:
- Android sent \`linked_account_id\`, \`video_link\`, \`current_views\`, \`caption_content\`, and \`analytics_file\`.
- Android did not send \`user_id\`.
- The API required \`user_id\` and trusted that client-supplied identity.

Changed on \`fix/api-user-payment-methods\`:
- Submission endpoint now requires \`auth:sanctum\`.
- Clipper identity comes from the authenticated token.
- \`linked_account_id\` must belong to the authenticated user.
- Inactive or missing campaigns are rejected.

### 4. Campaign list/detail routes

- Removed duplicate legacy \`GET /campaigns\` and incompatible detail response closures.
- Both routes now use \`Api\BountyController@index\` and \`Api\BountyController@show\`, whose fields match the Flutter campaign model.

### 5. Authentication logging

- Removed logging of the full login request, which included the user's password.
- Login logs now record generic events without email, password, or bearer token.

### 6. Wallet screen error handling

- \`WalletService.getPayoutMethods()\` no longer converts HTTP errors, unauthenticated responses, malformed JSON, or timeouts into an empty list.
- Withdrawal screen distinguishes an API loading failure from a genuinely empty bank list and provides a retry action.

## Validation status

- Flutter Android CI was enabled for \`fix/android-api-connectivity\`; its run must be checked for a final success before producing a new APK.
- Backend feature tests were added but have not yet been executed against a local Laravel test environment.
- Backend deployment is pending confirmation of the live payment-method table structure and foreign-key relationship.
- Do not merge either branch to \`main\` without review and owner approval.

## 7. TiDB production schema confirmation — 2026-12-04

This section supersedes the earlier assumption in section 1 that the live bank records were in `user_payment_methods`.

The owner supplied live TiDB `SHOW CREATE TABLE` output and count/join results:

| Check | Result |
|---|---:|
| `user_payout_methods` rows | 0 |
| `payout_methods` rows | 2 |
| `withdrawal_requests` rows | 8 |
| Withdrawals matching `user_payout_methods` | 0 |
| Withdrawals matching `payout_methods` | 8 |

The live DDL confirms:

- `payout_methods` columns include `id`, `user_id`, `bank_name`, `account_number`, `account_name`, and `is_primary`.
- `withdrawal_requests.payout_method_id` has a foreign key to `payout_methods.id` with `ON DELETE CASCADE`.
- `withdrawal_requests` contains `idempotency_key` and a unique key on (`user_id`, `idempotency_key`).
- `transactions.withdrawal_request_id` is unique and references `withdrawal_requests.id` with `ON DELETE SET NULL`.
- The `transactions.type` enum includes `withdrawal_refund`.

**Confirmed source of truth:** `payout_methods`. The earlier `user_payment_methods` assumption was incorrect; `user_payout_methods` exists but has zero rows in the supplied count result.

### Code alignment

Continue the payout/withdrawal integration on `fix/android-api-connectivity`:

- `PayoutMethod` explicitly maps to `payout_methods`.
- `GET /payout-methods` reads through the authenticated user's `payoutMethods` relationship and returns only the bank fields required by Android.
- The API withdrawal validates `exists:payout_methods,id`, verifies ownership against the authenticated user, verifies the PIN server-side, and requires a UUID `Idempotency-Key`.
- The API withdrawal uses a row lock and `WithdrawalLedgerService` so an ambiguous retry cannot debit the same request twice.
- The web withdrawal form and Xendit approval path use the same `PayoutMethod` model/table.
- The Android wallet service sends the bearer token, PIN, and persisted idempotency key; it reuses the key after an uncertain response.

The intermediate branch `fix/api-user-payment-methods` was built from the incorrect `user_payment_methods` assumption and does not contain the same server-side ledger/idempotency implementation. **Do not deploy that branch as-is.**

### Database safety

- No TiDB schema change is required based on the supplied DDL.
- Do not create, rename, drop, or copy payout tables.
- Do not alter the existing `withdrawal_requests.payout_method_id` foreign key; the live FK already targets the populated `payout_methods` table.
- Before the first live app test, verify that the two `payout_methods.user_id` values include the ID of the currently authenticated Android account. The aggregate counts alone do not prove ownership.

### CI results

- Laravel API CI run `47263695742` succeeded on MySQL 8: 8 tests passed, 48 assertions. Covered `PayoutMethodApiTest`, `WalletWithdrawalIdempotencyTest`, and `WalletWithdrawalPinTest`. Tested code/workflow commit: `9ec37bb552fdf6b1d7cd816b0452dc07bb80f730`.
- Flutter Android CI run `47248392843` succeeded: 8 Flutter tests passed and the Android debug APK was built. No Flutter source changed after that validation.

### Validation added

- `PayoutMethodApiTest` verifies authenticated-user isolation, confirms the endpoint reads `payout_methods` rather than the empty legacy `user_payout_methods` table, and checks the wallet dashboard bank payload.
- A MySQL 8 GitHub Actions workflow now runs `PayoutMethodApiTest`, `WalletWithdrawalIdempotencyTest`, and `WalletWithdrawalPinTest` on `fix/android-api-connectivity`.
