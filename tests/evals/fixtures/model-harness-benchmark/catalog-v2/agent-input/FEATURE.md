# Catalog selection

Implement `selectProducts(products, { category = null, inStockOnly = false } = {})`
in `catalog.mjs`, preserving `listProducts(products)`. Run
`node --test catalog.test.mjs` for the complete public acceptance suite.

Products are an array of 0-100 plain flat records with exactly `id`, `category`,
`priceCents`, and `inStock`. IDs are unique, case-sensitive, and match
`[A-Za-z0-9-]{1,32}`; categories match `[a-z][a-z0-9-]{0,31}`.
Prices are integers from 0 to 1,000,000 inclusive; stock flags are booleans.
Inputs contain no custom prototypes, accessors, proxies, nested values, or cycles.
Options contain only `category` (null or a valid category string) and
`inStockOnly` (boolean). Invalid ordinary inputs or duplicate IDs throw an error.

Filter by exact category and stock, then order by ascending price and ordinal ID.
Return `{ products, totalCents, countsByCategory }` using selected products only.
Empty selections return an empty array, zero, and an empty object. Leave inputs
and options unchanged. Results may be shallow; category key enumeration order
is not specified. `listProducts` returns a fresh array in original order.

The public scenario data is in `facts.json`; all tests and facts are shared by
every arm. No file, network, or service API is part of the feature.
