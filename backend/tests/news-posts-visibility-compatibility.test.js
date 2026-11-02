const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const test = require('node:test');

const root = path.resolve(__dirname, '..', '..');

test('news_posts visibility compatibility migration is idempotent and reconciles legacy rows', () => {
  const migration = fs.readFileSync(
    path.join(root, 'supabase/migrations/20261007_news_posts_visibility_compatibility.sql'),
    'utf8',
  );

  assert.match(migration, /ADD COLUMN IF NOT EXISTS visibility TEXT/);
  assert.match(migration, /SET visibility = CASE WHEN COALESCE\(is_visible, TRUE\) THEN 'public' ELSE 'private' END/);
  assert.match(migration, /DROP POLICY IF EXISTS "Public read published news posts"/);
  assert.match(migration, /COALESCE\(is_visible, TRUE\) = TRUE AND visibility = 'public'/);
});

test('CMS create and update payloads rely on is_visible as the compatibility source of truth', () => {
  const controller = fs.readFileSync(path.join(root, 'backend/controllers/domain.controller.js'), 'utf8');
  const createStart = controller.indexOf('async function createNewsPost');
  const updateStart = controller.indexOf('async function updateNewsPost');
  const deleteStart = controller.indexOf('async function deleteNewsPost');
  const createBlock = controller.slice(createStart, updateStart);
  const updateBlock = controller.slice(updateStart, deleteStart);

  assert.match(createBlock, /is_visible: Boolean\(is_visible\)/);
  assert.doesNotMatch(createBlock, /visibility:/);
  assert.match(updateBlock, /patch\.is_visible = Boolean\(is_visible\)/);
  assert.doesNotMatch(updateBlock, /patch\.visibility/);
});
