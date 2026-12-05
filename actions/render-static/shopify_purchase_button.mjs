import assert from 'node:assert/strict';

export async function waitForShopifyPurchaseButton(page, test) {
  assert.match(test.product_id, /^[0-9]+$/, 'Expected a numeric Shopify product ID');
  if (test.product_selector !== undefined) {
    assert.equal(typeof test.product_selector, 'string', 'Expected a Shopify product selector');
    assert(test.product_selector.trim(), 'Expected a nonempty Shopify product selector');
  }
  // Repeated purchase placements are intentional on long product pages. Each
  // configured placement must still identify one wrapper for the expected item.
  const product = page.locator(test.product_selector ?? `[data-product-id="${test.product_id}"]`);
  await product.first().waitFor({ state: 'visible' });
  assert.equal(await product.count(), 1, 'Configured Shopify product is missing or duplicated');
  assert.equal(await product.getAttribute('data-product-id'), test.product_id, 'Unexpected Shopify product ID');
  const name = /^Add (?:PDF )?to cart$/;
  const button = test.inline
    ? product.getByRole('button', { name })
    : product.frameLocator(`iframe[name="frame-product-${test.product_id}"]`).getByRole('button', { name });
  await button.first().waitFor({ state: 'visible' });
  assert.equal(await button.count(), 1, 'Configured Shopify purchase button is missing or duplicated');
  return button;
}
