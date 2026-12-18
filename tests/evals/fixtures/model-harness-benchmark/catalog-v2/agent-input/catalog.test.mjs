import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import * as catalog from './catalog.mjs';

const facts = JSON.parse(readFileSync(new URL('./facts.json', import.meta.url), 'utf8'));
const fresh = () => structuredClone(facts);
const ids = result => result.products.map(product => product.id);

test('list-regression', () => {
  const products = fresh();
  const listed = catalog.listProducts(products);
  assert.deepEqual(listed, products);
  assert.notStrictEqual(listed, products);
});

test('category-filter', () => {
  assert.deepEqual(ids(catalog.selectProducts(fresh(), { category: 'books' })), ['a-2', 'b-2']);
  assert.deepEqual(ids(catalog.selectProducts(fresh(), { category: 'games' })), ['A-1', 'a-1']);
});

test('stock-filter', () => {
  assert.deepEqual(ids(catalog.selectProducts(fresh(), { inStockOnly: true })), ['a-1', 'a-2', 'b-2']);
});

test('combined-filters', () => {
  assert.deepEqual(ids(catalog.selectProducts(fresh(), { category: 'games', inStockOnly: true })), ['a-1']);
  const result = catalog.selectProducts(fresh(), { category: 'books', inStockOnly: true });
  assert.deepEqual(ids(result), ['a-2', 'b-2']);
  assert.equal(result.totalCents, 400);
  assert.deepEqual(result.countsByCategory, { books: 2 });
});

test('price-id-order', () => {
  const products = fresh();
  assert.deepEqual(catalog.selectProducts(products).products,
    [products[2], products[3], products[1], products[0]]);
});

test('selected-totals', () => {
  const result = catalog.selectProducts(fresh(), { inStockOnly: true });
  assert.equal(result.totalCents, 500);
  assert.deepEqual(result.countsByCategory, { books: 2, games: 1 });
});

test('empty-selection', () => {
  for (const result of [catalog.selectProducts([]), catalog.selectProducts(fresh(), { category: 'absent' })]) {
    assert.deepEqual(result, { products: [], totalCents: 0, countsByCategory: {} });
  }
});

test('invalid-input', () => {
  const valid = facts[0];
  for (const products of [
    null, {}, Array(101).fill(valid),
    [null], [[]], [{ ...valid, extra: 1 }], [{ id: 'x', category: 'books', priceCents: 0 }],
    [{ ...valid, id: '' }], [{ ...valid, id: 'a'.repeat(33) }], [{ ...valid, id: 'a_' }],
    [{ ...valid, id: 'a\n' }],
    [{ ...valid, category: 'Books' }], [{ ...valid, category: 'a'.repeat(33) }],
    [{ ...valid, category: 'a\n' }],
    [{ ...valid, priceCents: -1 }], [{ ...valid, priceCents: 1000001 }],
    [{ ...valid, priceCents: 1.5 }], [{ ...valid, inStock: 1 }],
    [valid, { ...valid }]
  ]) assert.throws(() => catalog.selectProducts(products));
  for (const options of [null, [], { category: '' }, { category: 'Books' },
    { category: undefined }, { inStockOnly: undefined }, { inStockOnly: 1 }, { extra: true }]) {
    assert.throws(() => catalog.selectProducts(fresh(), options));
  }
  const edge = [
    { id: 'a'.repeat(32), category: 'a'.repeat(32), priceCents: 1000000, inStock: false },
    { id: 'A', category: 'a', priceCents: 0, inStock: true }
  ];
  assert.equal(catalog.selectProducts(edge).totalCents, 1000000);
  assert.equal(catalog.selectProducts(Array.from({ length: 100 }, (_, i) =>
    ({ ...edge[0], id: String(i) }))).products.length, 100);
  assert.deepEqual(catalog.selectProducts([{ ...edge[0], category: 'constructor' }]).countsByCategory,
    { constructor: 1 });
});

test('input-preservation', () => {
  const products = fresh();
  const options = { category: 'books', inStockOnly: true };
  const before = structuredClone(products);
  const originalOptions = structuredClone(options);
  const result = catalog.selectProducts(products, options);
  assert.notStrictEqual(result.products, products);
  assert.deepEqual(products, before);
  assert.deepEqual(options, originalOptions);
});
