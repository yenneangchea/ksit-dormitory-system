# KSIT Dormitory Security Hardening Audit

**Audit date:** 23 August 2026
**Scope:** Git repository contents, browser/server credential boundaries, current Supabase `public` schema RLS posture, and Vercel private-repository deployment compatibility.

> **Audit limitation:** This review inspected repository history-visible files and read-only production metadata. It did not expose, export, or rotate secrets, nor did it execute a production database migration. Findings that change production grants or functions require an approved maintenance window and a verified local restore first.

## Executive summary

The KSIT system follows a primarily server-mediated data model: browser code does not directly instantiate a Supabase client or query public tables, while the Express/Vercel server performs protected data access. The audit found no tracked `.env`, private-key, certificate, or actual token files. It also found and removed a source-code fallback that embedded a production URL and publishable key in a protected CSV-export utility.

The live database has RLS enabled on all 16 audited KSIT `public` tables. However, it has only one explicit RLS policy, while `anon` and `authenticated` retain broad SQL grants. RLS currently prevents normal browser-role table access because the tables have no matching policies, but the configuration is harder to reason about than an explicit server-only grant model. Supabase additionally reports one mutable function search path and one `SECURITY DEFINER` helper callable by public roles. The reviewed migration in this repository addresses those gaps, but it has **not** been applied to production pending explicit approval.

| Area | Current result | Risk level | Action taken or prepared |
|---|---|---|---|
| Tracked secrets | No tracked `.env`, private-key, certificate, or token files found. | Low | Replaced a PEM-like placeholder with a neutral placeholder to reduce false-positive secret scans. |
| Server credential boundary | Server bootstrap previously fell back to an anon key. | Medium | Changed both server copies to require `SUPABASE_SERVICE_ROLE_KEY`. |
| Protected CSV export | Script contained production URL/publishable-key fallbacks. | Medium | Removed all source-code credential and URL fallbacks; the script now requires server environment variables. |
| Live RLS | RLS enabled on 16 KSIT public tables; only one policy found. | Medium | Prepared a reviewed least-privilege migration; approval required before production application. |
| Database functions | `update_room_occupancy` has mutable `search_path`; `is_storage_staff()` is callable by `anon` and `authenticated` as `SECURITY DEFINER`. | Medium | Prepared function hardening statements in the reviewed migration. |
| GitHub/Vercel repository visibility | The ready Vercel deployment metadata reports the linked GitHub repository as `public`. Private-repository deployment is also supported when project/commit authorization conditions are satisfied. | Medium | Confirm the intended GitHub visibility; make the repository private only after confirming required collaborators and Vercel access remain available. [3] |

## Evidence collected

### Repository credential scan

The audit scanned tracked files for `.env`, certificates, common private-key markers, GitHub personal access token patterns, service-role JWT patterns, Telegram token patterns, and payment-secret patterns. No tracked operational secret file or actual secret was found. The only initial match was the intentionally nonfunctional Google service-account key placeholder in `backend/.env.example`; it was changed to avoid PEM-format false positives.

All production-only values remain server environment variables. Browser code was checked for Supabase client construction and table queries; no direct frontend `createClient(...)` or `.from(...)` query path was found. This supports reducing browser-role database privileges once the reviewed migration is approved.

### Supabase RLS and grants

The production project `ukdpgzbzrzosbxvsxifc` was queried read-only. RLS is enabled on the following KSIT tables: `academic_major_audit_logs`, `academic_majors`, `academic_profiles`, `attendances`, `buildings`, `maintenance_requests`, `news_posts`, `password_reset_requests`, `phone_verification_codes`, `room_applications`, `room_assignments`, `rooms`, `site_settings`, `student_bills`, `users`, and `utility_bills`.

The production policy catalog contained only the `phone_verification_codes` service-role policy. The Supabase advisor reports informational `rls_enabled_no_policy` findings for the other tables. In a server-mediated design, having no browser policies can deliberately deny browser-table access. However, broad grants to `anon` and `authenticated` remain present, so revoking them is appropriate defense in depth. [1]

The Supabase advisor also reported:

| Finding | Why it matters | Prepared remediation |
|---|---|---|
| `public.update_room_occupancy` has a mutable `search_path`. | A function with an uncontrolled search path can resolve objects unexpectedly. | Set `search_path = public, pg_temp`. |
| `public.is_storage_staff()` is `SECURITY DEFINER` and executable by `anon` / `authenticated`. | A public caller can invoke the helper through the REST RPC endpoint. | Revoke `EXECUTE` from `PUBLIC`, `anon`, and `authenticated` after confirming no browser flow depends on it. |
| Browser roles retain broad table/sequence grants. | RLS blocks access today, but explicit revocation reduces accidental exposure if a policy is later added incorrectly. | Revoke grants and establish default privilege revocation. |

## Reviewed production migration

The repository contains `supabase/migrations/20260823_server_only_rls_authorization_hardening.sql`. It is intentionally **not applied** by this audit. The migration:

1. Revokes table and sequence privileges from `anon` and `authenticated`, including future default grants.
2. Adds an explicit `service_role` all-operations policy to every known KSIT public table if missing.
3. Revokes direct execution of `public.is_storage_staff()` from public/browser roles when the function exists.
4. Pins `public.update_room_occupancy()` to `search_path = public, pg_temp`.

Before applying it, restore a current backup locally and run the four role dashboards, phone OTP, application submission, billing, attendance, and maintenance smoke tests. Then apply it through the Supabase migration workflow during a maintenance window, run the same production smoke tests, and re-run the Supabase Security Advisor. [1]

> **Decision required:** The migration changes live grants and function execution rights. Do not apply it solely from this document. An administrator must explicitly approve the production hardening migration after local verification.

## Operational controls

| Control | Required practice |
|---|---|
| GitHub repository | Keep the repository private. Enable branch protection on `main`, require pull-request review where practical, and keep GitHub secret scanning enabled. |
| Vercel | Keep `SUPABASE_SERVICE_ROLE_KEY`, Telegram token, JWT secret, Google Drive key, and KHQR token in Vercel’s server-only environment variables; never prefix them with `NEXT_PUBLIC_`. |
| Deployment identity | For private Git repositories, ensure the commit author is authorized for the connected Vercel project. Vercel protects private-repository deployments by checking project access. [3] |
| Repository visibility | The production deployment currently identifies the linked GitHub repository as public. Review this deliberately; if it should be private, change visibility in GitHub only after verifying the Vercel integration and required collaborator access. |
| Supabase | Use service-role credentials only in server execution. Use publishable/anon keys only where a browser-facing, policy-protected Supabase workflow is intentionally designed. |
| Backups | Create database, source, and storage archives; verify checksums; test local restores; keep immutable copies encrypted and offline. |
| Monitoring | Re-run Supabase Security Advisor after migrations and periodically review Vercel deployment logs and Telegram System Log notifications. |

## References

[1] [Supabase Database Linter — RLS Enabled, No Policy](https://supabase.com/docs/guides/database/database-linter?lint=0008_rls_enabled_no_policy)

[2] [Supabase Database Linter — Mutable Function Search Path](https://supabase.com/docs/guides/database/database-linter?lint=0011_function_search_path_mutable)

[3] [Vercel — Deploying Git Repositories](https://vercel.com/docs/git)
