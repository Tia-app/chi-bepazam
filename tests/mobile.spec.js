import { test, expect } from "@playwright/test";
import { mkdir } from "node:fs/promises";

async function chooseIngredient(page, group, id) {
  await page.locator(`.tab[data-group="${group}"]`).click();
  await page.locator(`.chip[data-id="${id}"]`).click();
}

async function chooseOmeletBase(page, includeOil = true) {
  await chooseIngredient(page, "protein", "egg");
  await chooseIngredient(page, "veg", "tomato");
  if (includeOil) await chooseIngredient(page, "pantry", "oil");
  await page.locator("#suggest").click();
  return page.locator('.dish-card[data-recipe-id="omelet-tomato"]');
}

test.beforeEach(async ({ page }) => {
  await page.goto("/");
  await page.evaluate(() => localStorage.clear());
});

test("mobile layout renders in Persian without horizontal overflow", async ({ page }) => {
  await expect(page).toHaveTitle(/چی بپزم/);
  await expect(page.locator("html")).toHaveAttribute("lang", "fa");
  await expect(page.locator("html")).toHaveAttribute("dir", "rtl");
  await expect(page.locator("#hero-title")).toBeVisible();
  await expect(page.locator("#picker")).toBeVisible();

  const dimensions = await page.evaluate(() => ({
    viewport: document.documentElement.clientWidth,
    content: document.documentElement.scrollWidth
  }));
  expect(dimensions.content).toBeLessThanOrEqual(dimensions.viewport);

  await mkdir("test-results", { recursive: true });
  await page.screenshot({ path: "test-results/mobile-home.png", fullPage: true });
});

test("ingredient matching, favorites and weekly planner work on mobile", async ({ page }) => {
  const recipe = await chooseOmeletBase(page, true);
  await expect(recipe).toBeVisible();
  await expect(recipe.locator(".status-banner.ready")).toContainText("همه مواد لازم را دارید");

  await recipe.locator('[data-favorite-toggle="omelet-tomato"]').click();
  await expect(recipe.locator('[data-favorite-toggle="omelet-tomato"]')).toHaveAttribute("aria-pressed", "true");
  await recipe.locator('[data-plan-add="omelet-tomato"]').click();

  await page.locator("#toolbox-open").click();
  await page.locator('.toolbox-tab[data-tool-tab="favorites"]').click();
  await expect(page.locator("#favorites-list")).toContainText("املت گوجه");

  await page.locator('.toolbox-tab[data-tool-tab="planner"]').click();
  await expect(page.locator("#plan-list")).toContainText("املت گوجه");

  await page.reload();
  await page.locator("#toolbox-open").click();
  await expect(page.locator("#favorites-list")).toContainText("املت گوجه");
});

test("one-missing-ingredient suggestions can populate the shopping list", async ({ page }) => {
  const recipe = await chooseOmeletBase(page, false);
  await expect(recipe).toBeVisible();
  await expect(recipe.locator(".status-banner.almost")).toContainText("روغن");

  await recipe.locator('[data-shopping-add="omelet-tomato"]').click();
  await page.locator("#toolbox-open").click();
  await page.locator('.toolbox-tab[data-tool-tab="shopping"]').click();
  await expect(page.locator("#shopping-list")).toContainText("روغن");
});
