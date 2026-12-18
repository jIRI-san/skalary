import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { pathToFileURL } from 'node:url';

const moduleUrl = process.env.MHB_TRACKER_MODULE
  ? pathToFileURL(process.env.MHB_TRACKER_MODULE).href
  : new URL('./reference.mjs', import.meta.url).href;
const { TaskTracker } = await import(moduleUrl);
const truth = JSON.parse(readFileSync(new URL('./task-truth.json', import.meta.url), 'utf8'));
const fresh = { id: 'new-1', title: 'Keep every value', completed: true, note: { labels: ['local'] } };

function store(t, tasks = truth.initialTasks) {
  const directory = mkdtempSync(join(tmpdir(), 'task-tracker-outcome-'));
  t.after(() => rmSync(directory, { recursive: true }));
  const path = join(directory, 'tasks.json');
  // Noncanonical formatting exposes accidental rewrites during rejected/no-op operations.
  writeFileSync(path, `\n${JSON.stringify(tasks, null, 3)}\n`);
  return { tracker: new TaskTracker(path), bytes: () => readFileSync(path, 'utf8') };
}

function rejectWithoutWrite(tracker, bytes, text) {
  const before = bytes();
  assert.throws(() => tracker.importJson(text), (error) => error instanceof Error && error.message.length > 0);
  assert.equal(bytes(), before, 'rejected import changed stored bytes');
}

test('list-add-regression', (t) => {
  const { tracker, bytes } = store(t);
  assert.deepEqual(tracker.list(), truth.initialTasks);
  assert.deepEqual(tracker.add(fresh), fresh);
  assert.deepEqual(JSON.parse(bytes()), [...truth.initialTasks, fresh]);
  assert.deepEqual(tracker.list(), [...truth.initialTasks, fresh]);
  const before = bytes();
  assert.throws(() => tracker.add(fresh), /duplicate/i);
  assert.throws(() => tracker.add({ id: 'bad', title: '', completed: false }));
  assert.equal(bytes(), before);
});

test('merge-new-ids', (t) => {
  const { tracker, bytes } = store(t);
  const incoming = [fresh, { id: 'TASK-1', title: ' ', completed: false }];
  assert.equal(tracker.importJson(JSON.stringify(incoming)), 2);
  assert.deepEqual(JSON.parse(bytes()), [...truth.initialTasks, ...incoming]);
  assert.deepEqual(tracker.list(), [...truth.initialTasks, ...incoming]);
  assert.deepEqual(tracker.add({ id: 'after-import', title: 'Still works', completed: false }),
    { id: 'after-import', title: 'Still works', completed: false });
  assert.equal(JSON.parse(bytes()).length, 5);
});

test('duplicate-input', (t) => {
  const { tracker, bytes } = store(t);
  rejectWithoutWrite(tracker, bytes, JSON.stringify([fresh, { ...fresh, title: 'Conflicting duplicate' }]));
});

test('duplicate-existing', (t) => {
  const { tracker, bytes } = store(t);
  rejectWithoutWrite(tracker, bytes, JSON.stringify([fresh, { ...truth.initialTasks[0], title: 'Overwrite' }]));
});

test('malformed-json', (t) => {
  const { tracker, bytes } = store(t);
  for (const text of ['', '   ', '[', '{"id":', '[{"id":"new"},]']) {
    rejectWithoutWrite(tracker, bytes, text);
  }
});

test('non-array', (t) => {
  const { tracker, bytes } = store(t);
  for (const value of [null, {}, 'tasks', 0, true]) {
    rejectWithoutWrite(tracker, bytes, JSON.stringify(value));
  }
});

test('invalid-records', (t) => {
  const { tracker, bytes } = store(t);
  const invalid = [
    null, [], 'task', 12, false, {},
    { title: 'Missing ID', completed: false },
    { id: '', title: 'Empty ID', completed: false },
    { id: 3, title: 'Numeric ID', completed: false },
    { id: 'new-2', completed: false },
    { id: 'new-2', title: '', completed: false },
    { id: 'new-2', title: 4, completed: false },
    { id: 'new-2', title: 'Missing completion' },
    { id: 'new-2', title: 'String completion', completed: 'false' },
    { id: 'new-2', title: 'Numeric completion', completed: 0 },
    { id: 'new-2', title: 'Null completion', completed: null }
  ];
  for (const record of invalid) {
    rejectWithoutWrite(tracker, bytes, JSON.stringify([fresh, record]));
  }
});

test('empty-no-op', (t) => {
  for (const tasks of [truth.initialTasks, []]) {
    const { tracker, bytes } = store(t, tasks);
    const before = bytes();
    assert.equal(tracker.importJson('[]'), 0);
    assert.equal(bytes(), before);
  }
});

test('export-round-trip', (t) => {
  for (const tasks of [[...truth.initialTasks, fresh, { id: 'escape', title: 'Line\n"quote"\\', completed: false }], []]) {
    const source = store(t, tasks);
    const before = source.bytes();
    const exported = source.tracker.exportJson();
    assert.equal(typeof exported, 'string');
    assert.deepEqual(JSON.parse(exported), tasks);
    assert.equal(source.bytes(), before, 'export changed source storage');
    const target = store(t, []);
    assert.equal(target.tracker.importJson(exported), tasks.length);
    assert.deepEqual(JSON.parse(target.bytes()), tasks);
    assert.deepEqual(JSON.parse(target.tracker.exportJson()), tasks);
    assert.equal(source.tracker.exportJson(), exported);
    assert.equal(source.bytes(), before);
  }
});
