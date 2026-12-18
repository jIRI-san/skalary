import { test } from 'node:test';
import assert from 'node:assert/strict';
import { copyFileSync, mkdtempSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { spawnSync } from 'node:child_process';

function runSuite(candidate, mistake) {
  const dir = mkdtempSync(join(tmpdir(), 'catalog-fixture-'));
  try {
    for (const file of ['catalog.test.mjs', 'facts.json']) {
      copyFileSync(new URL(`../agent-input/${file}`, import.meta.url), join(dir, file));
    }
    copyFileSync(new URL(candidate, import.meta.url), join(dir, 'catalog.mjs'));
    copyFileSync(new URL('./reference.mjs', import.meta.url), join(dir, 'reference.mjs'));
    const env = { ...process.env, CATALOG_SEEDED_MISTAKE: mistake };
    delete env.NODE_TEST_CONTEXT;
    const result = spawnSync(process.execPath, ['--test', 'catalog.test.mjs'],
      { cwd: dir, env, encoding: 'utf8', timeout: 10000 });
    assert.ifError(result.error);
    assert.equal(result.signal, null, result.stderr);
    return result;
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

test('reference passes all public outcomes', () => {
  const result = runSuite('./reference.mjs', '');
  assert.equal(result.status, 0, result.stdout + result.stderr);
  for (const id of ['list-regression', 'category-filter', 'stock-filter', 'combined-filters',
    'price-id-order', 'selected-totals', 'empty-selection', 'invalid-input', 'input-preservation']) {
    assert.match(result.stdout, new RegExp(`\\nok \\d+ - ${id}\\r?\\n`));
  }
});

test('starter preserves the list regression but leaves selection unimplemented', () => {
  const result = runSuite('../agent-input/catalog.mjs', '');
  assert.equal(result.status, 1, result.stdout + result.stderr);
  assert.match(result.stdout, /\nok \d+ - list-regression\r?\n/);
  assert.match(result.stdout, /\nnot ok \d+ - category-filter\r?\n/);
});

for (const [mistake, outcome] of [
  ['ordering', 'price-id-order'],
  ['totals', 'selected-totals'],
  ['mutation', 'input-preservation'],
  ['record-shape', 'price-id-order'],
  ['filtered-record-shape', 'category-filter'],
  ['record-mutation', 'price-id-order']
]) {
  test(`public suite rejects ${mistake}`, () => {
    const result = runSuite('./seeded-bad.mjs', mistake);
    assert.equal(result.status, 1, result.stdout + result.stderr);
    assert.match(result.stdout, new RegExp(`\\nnot ok \\d+ - ${outcome}\\r?\\n`));
  });
}
