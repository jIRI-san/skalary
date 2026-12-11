import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync, readdirSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { spawnSync } from 'node:child_process';

function runOutcomes(module, behavior = '') {
  const env = {
    ...process.env,
    MHB_TRACKER_MODULE: fileURLToPath(new URL(module, import.meta.url)),
    MHB_SEEDED_BAD_BEHAVIOR: behavior
  };
  // Each candidate needs a fresh runner, not the parent's node:test child protocol.
  delete env.NODE_TEST_CONTEXT;
  const result = spawnSync(process.execPath,
    ['--test', '--test-reporter=tap', fileURLToPath(new URL('./outcomes.test.mjs', import.meta.url))],
    {
      encoding: 'utf8',
      timeout: 10000,
      env
    });
  assert.ifError(result.error);
  assert.equal(result.signal, null, result.stderr);
  return result;
}

test('reference passes every frozen outcome', () => {
  const result = runOutcomes('./reference.mjs');
  assert.equal(result.status, 0, result.stdout + result.stderr);
  const truth = JSON.parse(readFileSync(new URL('./task-truth.json', import.meta.url), 'utf8'));
  for (const { id } of truth.outcomes) assert.match(result.stdout, new RegExp(`\\nok \\d+ - ${id}\\r?\\n`));
});

test('initial task truth and agent-only packaging stay separate', () => {
  const agent = new URL('../agent-input/', import.meta.url);
  assert.deepEqual(readdirSync(agent).sort(),
    ['FEATURE.md', 'answer-card.json', 'tasks.json', 'tracker.mjs', 'visible.test.mjs']);
  const truth = JSON.parse(readFileSync(new URL('./task-truth.json', import.meta.url), 'utf8'));
  assert.deepEqual(JSON.parse(readFileSync(new URL('tasks.json', agent), 'utf8')), truth.initialTasks);
  for (const file of ['tracker.mjs', 'visible.test.mjs']) {
    assert.doesNotMatch(readFileSync(new URL(file, agent), 'utf8'), /evaluator|reference\.mjs|outcomes\.test/);
  }
});

test('starting tracker retains a real unimplemented feature', () => {
  const result = runOutcomes('../agent-input/tracker.mjs');
  assert.equal(result.status, 1, result.stdout + result.stderr);
  assert.match(result.stdout, /\nok \d+ - list-add-regression\r?\n/);
  assert.match(result.stdout, /\nnot ok \d+ - merge-new-ids\r?\n/);
});

for (const [behavior, failures] of [
  ['replace', ['merge-new-ids', 'duplicate-existing']],
  ['duplicates', ['duplicate-input', 'duplicate-existing']],
  ['partial-write', ['duplicate-input', 'duplicate-existing', 'invalid-records']],
  ['invalid-records', ['invalid-records']],
  ['empty-clears', ['empty-no-op']],
  ['export-mutates', ['export-round-trip']],
  ['export-loses-values', ['export-round-trip']],
  ['add-regression', ['list-add-regression']]
]) {
  test(`seeded ${behavior} is rejected for the expected outcomes`, () => {
    const result = runOutcomes('./seeded-bad.mjs', behavior);
    assert.equal(result.status, 1, result.stdout + result.stderr);
    for (const id of failures) {
      assert.match(result.stdout, new RegExp(`\\nnot ok \\d+ - ${id}\\r?\\n`), result.stdout + result.stderr);
    }
  });
}
