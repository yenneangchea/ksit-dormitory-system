const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const root = path.resolve(__dirname, '..', '..');
const read = (...segments) => fs.readFileSync(path.join(root, ...segments), 'utf8');

test('server-only Supabase clients require a service-role key and occupancy export has no credential fallback', () => {
  for (const file of ['backend/config/supabase.js', 'frontend/server/config/supabase.js']) {
    const source = read(file);
    assert.match(source, /const key = process\.env\.SUPABASE_SERVICE_ROLE_KEY;/);
    assert.doesNotMatch(source, /SUPABASE_SERVICE_ROLE_KEY \|\| process\.env\.SUPABASE_ANON_KEY/);
  }
  const exporter = read('backend/scripts/export-occupancy-csv.mjs');
  assert.match(exporter, /Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY/);
  assert.doesNotMatch(exporter, /ukdpgzbzrzosbxvsxifc|sb_publishable_/);
});

test('the reviewed hardening migration revokes browser-role table access and narrows helper execution', () => {
  const migration = read('supabase/migrations/20260823_server_only_rls_authorization_hardening.sql');
  assert.match(migration, /REVOKE ALL PRIVILEGES ON ALL TABLES IN SCHEMA public FROM anon, authenticated/);
  assert.match(migration, /ksit_service_role_server_access/);
  assert.match(migration, /REVOKE EXECUTE ON FUNCTION public\.is_storage_staff\(\) FROM PUBLIC, anon, authenticated/);
  assert.match(migration, /ALTER FUNCTION public\.update_room_occupancy\(\) SET search_path = public, pg_temp/);
});
