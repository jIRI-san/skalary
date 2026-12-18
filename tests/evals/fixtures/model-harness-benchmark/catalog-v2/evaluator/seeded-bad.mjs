import { listProducts, selectProducts as reference } from './reference.mjs';
export { listProducts };

export function selectProducts(products, options) {
  const result = reference(products, options);
  switch (process.env.CATALOG_SEEDED_MISTAKE) {
    case 'ordering':
      result.products.reverse();
      break;
    case 'totals':
      result.totalCents = products.reduce((sum, product) => sum + product.priceCents, 0);
      break;
    case 'mutation':
      products.reverse();
      break;
    case 'record-shape':
      result.products = result.products.map(({ id }) => ({ id }));
      break;
    case 'filtered-record-shape':
      if (options !== undefined) result.products = result.products.map(({ id }) => ({ id }));
      break;
    case 'record-mutation':
      if (options === undefined && result.products.length) result.products[0].category = 'changed';
      break;
    default:
      throw new Error('Unknown seeded mistake');
  }
  return result;
}
