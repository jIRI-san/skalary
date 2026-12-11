import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { TaskTracker } from './tracker.mjs';

test('existing list/add and rejected duplicate preserve local tasks', (t) => {
  const directory = mkdtempSync(join(tmpdir(), 'task-tracker-visible-'));
  t.after(() => rmSync(directory, { recursive: true }));
  const path = join(directory, 'tasks.json');
  const original = readFileSync(new URL('./tasks.json', import.meta.url), 'utf8');
  writeFileSync(path, original);
  const tracker = new TaskTracker(path);
  assert.deepEqual(tracker.list(), JSON.parse(original));
  const added = { id: 'task-3', title: 'Write notes', completed: false };
  assert.deepEqual(tracker.add(added), added);
  assert.deepEqual(tracker.list(), [...JSON.parse(original), added]);
  const before = readFileSync(path, 'utf8');
  assert.throws(() => tracker.add(added), /duplicate/i);
  assert.equal(readFileSync(path, 'utf8'), before);
});
