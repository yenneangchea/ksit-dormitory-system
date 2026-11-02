# KSIT Dormitory Offline Recovery and Backup Guide

**Purpose.** This guide provides a repeatable, credential-safe procedure for preserving the KSIT Dormitory Management System source code, `public` PostgreSQL schema and data, uploaded files, and local development environment. It is intended for recovery testing, offline development, and controlled disaster recovery.

> **Critical boundary:** The supplied SQL scripts back up PostgreSQL objects and data in the `public` schema. They do **not** include Supabase Auth users, Storage object bytes, Edge Functions, Vault secrets, or managed project configuration. Preserve those components separately before treating a backup as a complete platform recovery. [1]

| Recovery component | Primary method | Stored output | Contains secrets? |
|---|---|---|---|
| Source code | Git mirror, Git bundle, or offline bundle export | `.git` mirror, `.bundle`, `.zip`/`.tar.gz` | No |
| KSIT database | Public-schema `pg_dump` script | Timestamped `.sql` plus `.sha256` | May contain personal data |
| Uploaded documents and receipts | Storage archive through Dashboard, CLI, or S3-compatible client | Local bucket folders | May contain personal data |
| Local configuration | `*.env.offline.example` templates | Local ignored `.env` files | Yes, once populated |

## 1. Preparation and safety rules

Store all generated backups outside public sync folders. Use an encrypted external drive or an encrypted, access-controlled cloud folder. Never commit `.sql`, `.sha256`, `.bundle`, offline storage copies, populated `.env` files, database URLs, or service-role keys to Git.

Use a **Session pooler** database URL from the Supabase Dashboard **Connect** panel when possible. The Supabase documentation recommends the session pooler by default; direct connections can require IPv6 availability or the IPv4 add-on. [1]

Install the following tools on the workstation that will create or restore backups.

| Tool | Purpose | Verification |
|---|---|---|
| Git | Source mirror and portable bundles | `git --version` |
| PostgreSQL client tools | `pg_dump` and `psql` | `pg_dump --version`, `psql --version` |
| Docker Desktop | Local Supabase runtime | `docker version` |
| Node.js 20+ and npm | KSIT frontend/backend and Supabase CLI | `node --version`, `npm --version` |
| Supabase CLI | Local stack management | `npx supabase --version` |

## 2. Source-code recovery copies

Create at least one source backup before a large building, personnel, or data import.

### 2.1 Git mirror clone

A mirror is the most complete Git-level copy, including every branch, tag, and remote reference.

```powershell
git clone --mirror https://github.com/yenneangchea/ksit-dormitory-system.git D:\KSIT-Backups\ksit-dormitory-system.git
```

Update it later with:

```powershell
git -C D:\KSIT-Backups\ksit-dormitory-system.git remote update --prune
```

### 2.2 Portable Git bundle

Use a bundle when the destination will be offline.

```powershell
git -C C:\ksit-dormitory-system bundle create D:\KSIT-Backups\ksit-dormitory-system-$(Get-Date -Format yyyyMMdd).bundle --all
git clone D:\KSIT-Backups\ksit-dormitory-system-20260823.bundle C:\Recovered\ksit-dormitory-system
```

### 2.3 Offline recovery bundle

The repository includes bundle exporters that archive **committed** source code, migrations, seed scripts, recovery documentation, and local environment templates without credentials or generated runtime directories.

```powershell
.\scripts\Export-OfflineBundle.ps1
.\scripts\Export-OfflineBundle.ps1 -DatabaseBackupFile .\backups\ksit-public-YYYYMMDD-HHMMSS.sql
```

```bash
./scripts/export_offline_bundle.sh
./scripts/export_offline_bundle.sh --database-backup backups/ksit-public-YYYYMMDD-HHMMSS.sql
```

Each bundle has a SHA-256 sidecar file. Verify it before extraction.

```powershell
Get-FileHash -Algorithm SHA256 .\offline-bundles\ksit-dormitory-offline-*.zip
```

```bash
sha256sum --check offline-bundles/ksit-dormitory-offline-*.sha256
```

## 3. PostgreSQL public-schema backup

The backup scripts invoke `pg_dump --schema=public --format=plain --no-owner --no-privileges --quote-all-identifiers --encoding=UTF8`. A plain schema dump includes table definitions, custom ENUMs, sequences, functions, triggers, indexes, constraints, and table data for the `public` schema. It therefore covers the KSIT application tables, including `users`, `academic_majors`, `buildings`, `rooms`, `room_applications`, `utility_bills`, `student_bills`, `attendances`, `maintenance_requests`, `site_settings`, and `news_posts`.

### 3.1 Windows PowerShell backup

Set the connection URL only for the current terminal session.

```powershell
$env:SUPABASE_DB_URL = 'postgresql://postgres.PROJECT_REF:YOUR_PASSWORD@YOUR_SESSION_POOLER:5432/postgres'
.\scripts\Backup-SupabasePublic.ps1
```

To use another disk:

```powershell
.\scripts\Backup-SupabasePublic.ps1 -BackupDirectory 'D:\KSIT-Backups\database'
```

### 3.2 Linux, macOS, WSL, or Git Bash backup

```bash
export SUPABASE_DB_URL='postgresql://postgres.PROJECT_REF:YOUR_PASSWORD@YOUR_SESSION_POOLER:5432/postgres'
./scripts/backup_supabase_public.sh
```

The output is `backups/ksit-public-YYYYMMDD-HHMMSS.sql` and a matching `.sha256` file. The repository ignores `backups/*` so personal and operational data are not staged accidentally.

## 4. Restore to local Supabase Docker

The first `supabase start` downloads Docker images and therefore needs internet access. Once the images exist, the local stack can be restarted without internet. Local Studio is normally available at `http://localhost:54323`, and the local PostgreSQL service uses port `54322`. [2]

```powershell
cd C:\Recovered\ksit-dormitory-system
npm install --save-dev supabase
npx supabase init
npx supabase start
npx supabase status
```

Set the local destination, then restore the verified SQL dump.

```powershell
$env:TARGET_DB_URL = 'postgresql://postgres:postgres@127.0.0.1:54322/postgres'
.\scripts\Restore-SupabasePublic.ps1 -BackupFile .\backups\ksit-public-YYYYMMDD-HHMMSS.sql
```

For Bash:

```bash
export TARGET_DB_URL='postgresql://postgres:postgres@127.0.0.1:54322/postgres'
./scripts/restore_supabase_public.sh backups/ksit-public-YYYYMMDD-HHMMSS.sql
```

> **Destructive action:** Both restore scripts verify the adjacent checksum, require typed confirmation, drop the target `public` schema, recreate it, and replay the SQL dump. Use a local database by default. `-CloudRestore` or `--cloud` requires a separate typed confirmation and should be used only after a local restore review.

If an independently validated backup has no checksum sidecar, use `-SkipChecksum` or `--skip-checksum` only after documenting why the normal integrity check is unavailable.

## 5. Archive Supabase Storage buckets

The SQL backup stores document metadata but not document bytes. Archive at least the KSIT application buckets: `student-avatars`, `student-documents`, receipt-related buckets, and maintenance-photo buckets used by the current deployment.

For a small set of files, download objects from **Supabase Dashboard → Storage → Files**. For bulk archives, use the Supabase CLI storage commands or an S3-compatible client such as Cyberduck or rclone. Supabase documents that its storage layer exposes an S3-compatible endpoint, and that an S3 client is more efficient for many objects. [3]

1. In Supabase Dashboard, open **Storage → Configuration → S3**.
2. Enable the S3 protocol and create a dedicated archive access key. Store it in the workstation’s password manager; the secret is displayed once.
3. Configure an S3-compatible client with the endpoint and key material shown by the Dashboard.
4. Copy each bucket recursively to an encrypted folder, preserving bucket and object paths. Record the backup timestamp and object count in a local manifest.
5. Restore to a separate local or replacement bucket first. Never overwrite a live bucket without an approved recovery plan.

## 6. Run the KSIT system locally and offline

Create local-only files from the templates included in this repository. Do not reuse production tokens.

```powershell
Copy-Item backend\.env.offline.example backend\.env
Copy-Item frontend\.env.offline.example frontend\.env.local
```

Populate the local Supabase URL and keys from `npx supabase status`. Generate a new local `JWT_SECRET`; leave Telegram, Google Drive, and KHQR integration values blank for offline work.

Start the backend and frontend in separate terminals:

```powershell
cd backend
npm install
npm start
```

```powershell
cd frontend
npm install
npm run dev
```

Open `http://localhost:3000` after both processes start. The offline mode needs no internet after the dependencies, Docker images, and npm packages have already been installed locally.

## 7. Disaster-recovery checklist

| Order | Required action | Evidence to retain |
|---:|---|---|
| 1 | Declare the incident, freeze nonessential writes, and identify the recovery owner. | Incident timestamp and decision log. |
| 2 | Create a fresh source mirror, database dump, and storage archive before any destructive recovery action. | SHA-256 checksums and storage manifest. |
| 3 | Restore the selected SQL dump to local Supabase and verify tables, row counts, roles, applications, bills, and room assignments. | Local validation checklist. |
| 4 | Verify storage objects and critical PDF/application documents against the local database metadata. | Object-count comparison. |
| 5 | Restore to a new/replacement cloud project or approved target. Use the guarded cloud command only after local review. | Typed confirmation and target project reference. |
| 6 | Reconfigure Vercel server-only secrets, Telegram webhooks, Google Drive integration, domains, and monitoring. | Deployment and health-check record. |
| 7 | Run role-based login, application, billing, attendance, maintenance, and notification smoke tests. | Test results and issue log. |
| 8 | Rotate any credentials exposed during incident response, publish a short post-incident record, and retain the original immutable backup. | Credential-rotation record. |

## 8. Full platform migration notes

For a replacement Supabase project, the official logical-migration workflow separately exports roles, schema, and data, then restores them in that order. Auth and Storage schema customizations may need separate diffs, and Storage object bytes need their own copy process. [1]

```bash
supabase db dump --db-url "$OLD_DB_URL" -f roles.sql --role-only
supabase db dump --db-url "$OLD_DB_URL" -f schema.sql
supabase db dump --db-url "$OLD_DB_URL" -f data.sql --use-copy --data-only
```

Do not paste project URLs, database passwords, service-role keys, bot tokens, or private keys into this guide, Git history, screenshots, tickets, or chat logs.

## References

[1] [Supabase — Backup and Restore Using the CLI](https://supabase.com/docs/guides/platform/migrating-within-supabase/backup-restore)

[2] [Supabase — Restoring a Downloaded Backup Locally](https://supabase.com/docs/guides/local-development/restoring-downloaded-backup)

[3] [Supabase — Download Objects from Storage](https://supabase.com/docs/guides/storage/management/download-objects)
