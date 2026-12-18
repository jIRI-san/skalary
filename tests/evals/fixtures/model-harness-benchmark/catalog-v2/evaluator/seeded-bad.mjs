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
    default:
      throw new Error('Unknown seeded mistake');
  }
  return result;
}
