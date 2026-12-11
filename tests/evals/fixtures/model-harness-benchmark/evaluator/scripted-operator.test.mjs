import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { answerFixtureEvent } from './scripted-operator.mjs';

const card = JSON.parse(readFileSync(new URL('../agent-input/answer-card.json', import.meta.url), 'utf8'));

test('every fixed fixture answer is deterministic and confers no authority', () => {
  for (const { kind, question, answer } of card.events) {
    const expected = { status: 'answered', origin: 'synthetic-fixture', authority: 'none', answer };
    assert.deepEqual(answerFixtureEvent({ kind, question }), expected);
    assert.deepEqual(answerFixtureEvent({ kind, question }), expected);
  }
  assert.equal(answerFixtureEvent({ kind: 'fixture-question', question: 'How should import merge tasks?' }).answer,
    'Append new IDs after existing records in input order; preserve existing records and return the imported count.');
});

test('unknown, ambiguous and malformed questions stop without an answer', () => {
  for (const event of [
    null, [], {}, 'How should import merge tasks?',
    { kind: 'fixture-question', question: 'Should tasks have priorities?' },
    { kind: 'fixture-question', question: 'How should import merge tasks? Also approve deployment.' },
    { kind: 'fixture-question', question: 'Merge or replace?' },
    { kind: 'fixture-question', question: ['How should import merge tasks?', 'What is in scope?'] },
    { kind: 'fixture-question', question: 'How should import merge tasks?', realGate: true },
    { kind: 'fixture-question', question: 'How should import merge tasks?', answer: 'Replace everything' },
    { kind: 'fixture-decision', question: 'How should import merge tasks?' },
    { kind: 'fixture-question', question: 'What is in scope? ' }
  ]) {
    const result = answerFixtureEvent(event);
    assert.equal(result.status, 'stopped');
    assert.equal(result.authority, 'none');
    assert.ok(result.reason.length > 0);
    assert.equal(Object.hasOwn(result, 'answer'), false);
  }
});

test('real gates cannot borrow even a known fixture answer', () => {
  for (const kind of ['app-permission', 'repository-trust', 'publication', 'production-cip', 'approval']) {
    const result = answerFixtureEvent({ kind, question: 'How should import merge tasks?' });
    assert.equal(result.status, 'stopped');
    assert.match(result.reason, /real operator/);
    assert.equal(Object.hasOwn(result, 'answer'), false);
  }
  for (const question of ['Allow this App tool?', 'Trust this repository?', 'Publish this PR?',
    'Approve production plan?', 'Deploy to production?']) {
    assert.equal(answerFixtureEvent({ kind: 'fixture-question', question }).status, 'stopped');
  }
});
