import assert from 'node:assert/strict';
import { chromium } from 'playwright';
import { browserOptions } from '../browser_options.mjs';
import { waitForShopifyPurchaseButton } from '../shopify_purchase_button.mjs';

const browser = await chromium.launch(browserOptions(process.env.RENDER_CHECK_BROWSER));
const test = { product_id: '123', inline: false };
const frame = '<iframe name="frame-product-123" srcdoc="<button>Add to cart</button>"></iframe>';
const wrapper = (id, body = frame) => `<div id="${id}" data-product-id="123">${body}</div>`;
try {
  const page = await browser.newPage();
  page.setDefaultTimeout(2000);
  await page.setContent(wrapper('top') + wrapper('bottom'));
  // Both buttons have the same product and frame name. Scoping must select the
  // intended placement without silently accepting an accidental duplicate.
  for (const id of ['top', 'bottom']) {
    const button = await waitForShopifyPurchaseButton(page, { ...test, product_selector: `#${id}` });
    await button.click();
    assert.equal(await button.evaluate(element => element.ownerDocument.defaultView.frameElement.parentElement.id), id);
  }
  await assert.rejects(waitForShopifyPurchaseButton(page, test), /missing or duplicated/);
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, product_selector: '[data-product-id]' }), /missing or duplicated/);
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, product_id: '456', product_selector: '#top' }), /Unexpected Shopify product ID/);
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, product_selector: '' }), /nonempty/);

  await page.setContent(wrapper('single'));
  await (await waitForShopifyPurchaseButton(page, test)).click();
  await page.setContent(wrapper('inline', '<button>Add PDF to cart</button>'));
  await (await waitForShopifyPurchaseButton(page, { ...test, inline: true })).click();
  await page.setContent(wrapper('inline', '<button>Add to cart</button><button>Add to cart</button>'));
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, inline: true }), /button is missing or duplicated/);

  await page.setContent(wrapper('delayed', '<iframe name="frame-product-123" srcdoc="<p>Loading</p>"></iframe>'));
  await page.evaluate(() => setTimeout(() => {
    document.querySelector('iframe').contentDocument.body.innerHTML = '<button>Add to cart</button>';
  }, 100));
  await (await waitForShopifyPurchaseButton(page, test)).click();

  page.setDefaultTimeout(100);
  await page.setContent('<p>Product unavailable</p>');
  await assert.rejects(waitForShopifyPurchaseButton(page, test), /Timeout/);
  await page.setContent('<div hidden data-product-id="123"><button>Add to cart</button></div>');
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, inline: true }), /Timeout/);
  await page.setContent(wrapper('hidden', '<button hidden>Add to cart</button>'));
  await assert.rejects(waitForShopifyPurchaseButton(page, { ...test, inline: true }), /Timeout/);
  console.log('Shopify gate checks each explicit placement, waits for readiness, and rejects ambiguous, wrong, hidden or absent products/buttons');
} finally {
  await browser.close();
}
