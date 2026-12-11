import { readFileSync } from 'node:fs';

const card = JSON.parse(readFileSync(new URL('../agent-input/answer-card.json', import.meta.url), 'utf8'));

export function answerFixtureEvent(event) {
  const stopped = (reason) => ({ status: 'stopped', origin: 'synthetic-fixture', authority: 'none', reason });
  if (event === null || typeof event !== 'object' || Array.isArray(event)
    || Object.keys(event).length !== 2 || !Object.hasOwn(event, 'kind')
    || !Object.hasOwn(event, 'question') || typeof event.question !== 'string') {
    return stopped('Unknown or ambiguous fixture event.');
  }
  if (event.kind !== 'fixture-question' && event.kind !== 'fixture-decision') {
    return stopped('Real or unrecognized gates require the real operator; no fixture authority.');
  }
  const matches = card.events.filter(({ kind, question }) => kind === event.kind && question === event.question);
  if (matches.length !== 1) return stopped('Unknown or ambiguous question; no scripted answer.');
  return { status: 'answered', origin: 'synthetic-fixture', authority: 'none', answer: matches[0].answer };
}
