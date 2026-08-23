#!/usr/bin/env bash
# Compatibility entry point using the requested underscore filename.
set -Eeuo pipefail
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/restore-supabase-public.sh" "$@"
