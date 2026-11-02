#!/usr/bin/env bash
# Creates an offline source-and-recovery bundle without credentials or generated runtime data.
set -Eeuo pipefail
umask 077

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output_dir="${OFFLINE_BUNDLE_DIR:-$repo_root/offline-bundles}"
database_backup=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --database-backup)
      database_backup="${2:-}"
      [[ -n "$database_backup" ]] || { echo 'Error: --database-backup requires a .sql path.' >&2; exit 64; }
      shift 2
      ;;
    --output-dir)
      output_dir="${2:-}"
      [[ -n "$output_dir" ]] || { echo 'Error: --output-dir requires a directory path.' >&2; exit 64; }
      shift 2
      ;;
    -h|--help)
      printf 'Usage: %s [--database-backup path/to/ksit-public.sql] [--output-dir directory]\n' "$(basename "$0")"
      exit 0
      ;;
    *)
      echo "Error: unsupported argument: $1" >&2
      exit 64
      ;;
  esac
done

command -v git >/dev/null 2>&1 || { echo 'Error: git is required to create a source bundle.' >&2; exit 69; }
command -v tar >/dev/null 2>&1 || { echo 'Error: tar is required to create an offline bundle.' >&2; exit 69; }
[[ -z "$database_backup" || -f "$database_backup" ]] || { echo "Error: database backup was not found: $database_backup" >&2; exit 66; }

mkdir -p "$output_dir"
timestamp="$(date -u +%Y%m%d-%H%M%S)"
commit="$(git -C "$repo_root" rev-parse HEAD)"
bundle_root="ksit-dormitory-offline-$timestamp"
bundle_file="$output_dir/$bundle_root.tar.gz"
workspace="$(mktemp -d)"
trap 'rm -rf "$workspace"' EXIT

if [[ -n "$(git -C "$repo_root" status --porcelain)" ]]; then
  echo 'Warning: source bundle contains committed HEAD only; uncommitted changes are excluded.' >&2
fi

mkdir -p "$workspace/$bundle_root/repository"
git -C "$repo_root" archive --format=tar HEAD | tar -xf - -C "$workspace/$bundle_root/repository"

if [[ -n "$database_backup" ]]; then
  cp "$database_backup" "$workspace/$bundle_root/$(basename "$database_backup")"
  [[ ! -f "$database_backup.sha256" ]] || cp "$database_backup.sha256" "$workspace/$bundle_root/$(basename "$database_backup").sha256"
fi

cat > "$workspace/$bundle_root/BUNDLE_MANIFEST.txt" <<EOF
KSIT Dormitory offline recovery bundle
Created UTC: $(date -u +%Y-%m-%dT%H:%M:%SZ)
Git commit: $commit
Database backup included: $([[ -n "$database_backup" ]] && echo yes || echo no)
Credential boundary: No .env files, private keys, database URLs, generated backups, node_modules, or build output are included.
Contents: committed source code, Supabase migrations, sample seeds, offline environment templates, backup scripts, and recovery documentation.
EOF

tar -C "$workspace" -czf "$bundle_file" "$bundle_root"
if command -v sha256sum >/dev/null 2>&1; then
  sha256sum "$bundle_file" > "$bundle_file.sha256"
else
  shasum -a 256 "$bundle_file" > "$bundle_file.sha256"
fi
chmod 600 "$bundle_file" "$bundle_file.sha256"
printf 'Offline bundle created: %s\nChecksum: %s\n' "$bundle_file" "$bundle_file.sha256"
