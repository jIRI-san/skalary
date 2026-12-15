const idPattern = /^[A-Za-z0-9-]{1,32}(?![\s\S])/;
const categoryPattern = /^[a-z][a-z0-9-]{0,31}(?![\s\S])/;
const fields = ['id', 'category', 'priceCents', 'inStock'];

export function listProducts(products) {
  return [...products];
}

export function selectProducts(products, options = {}) {
  if (!Array.isArray(products) || products.length > 100) throw new Error('Invalid products');
  if (options === null || typeof options !== 'object' || Array.isArray(options)
      || Object.keys(options).some(key => !['category', 'inStockOnly'].includes(key))) {
    throw new Error('Invalid options');
  }
  const category = Object.hasOwn(options, 'category') ? options.category : null;
  const inStockOnly = Object.hasOwn(options, 'inStockOnly') ? options.inStockOnly : false;
  if ((category !== null && (typeof category !== 'string' || !categoryPattern.test(category)))
      || typeof inStockOnly !== 'boolean') throw new Error('Invalid options');

  const seen = new Set();
  for (const product of products) {
    if (product === null || typeof product !== 'object' || Array.isArray(product)
        || Object.keys(product).length !== fields.length
        || fields.some(field => !Object.hasOwn(product, field))
        || typeof product.id !== 'string' || !idPattern.test(product.id)
        || typeof product.category !== 'string' || !categoryPattern.test(product.category)
        || !Number.isInteger(product.priceCents) || product.priceCents < 0 || product.priceCents > 1000000
        || typeof product.inStock !== 'boolean' || seen.has(product.id)) {
      throw new Error('Invalid product');
    }
    seen.add(product.id);
  }
  const selected = products.filter(product =>
    (category === null || product.category === category) && (!inStockOnly || product.inStock));
  selected.sort((a, b) => a.priceCents - b.priceCents || (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
  const countsByCategory = {};
  let totalCents = 0;
  for (const product of selected) {
    totalCents += product.priceCents;
    countsByCategory[product.category] = Object.hasOwn(countsByCategory, product.category)
      ? countsByCategory[product.category] + 1 : 1;
  }
  return { products: selected, totalCents, countsByCategory };
}
