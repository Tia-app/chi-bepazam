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

test("ingredient selection stays visibly synchronized across category changes", async ({ page }) => {
  const egg = page.locator('.chip[data-id="egg"]');
  await expect(egg).toHaveAttribute("aria-pressed", "false");

  await egg.click();
  await expect(egg).toHaveAttribute("aria-pressed", "true");
  await expect(page.locator("#tray")).toBeVisible();
  await expect(page.locator("#selection-count")).toContainText("۱ ماده");

  const vegetableTab = page.locator('.tab[data-group="veg"]');
  await vegetableTab.click();
  await expect(vegetableTab).toHaveAttribute("aria-selected", "true");
  const tomato = page.locator('.chip[data-id="tomato"]');
  await tomato.click();
  await expect(tomato).toHaveAttribute("aria-pressed", "true");
  await expect(page.locator("#selection-count")).toContainText("۲ ماده");

  await page.locator('.tab[data-group="protein"]').click();
  await expect(egg).toHaveAttribute("aria-pressed", "true");
  await egg.click();
  await expect(egg).toHaveAttribute("aria-pressed", "false");
  await expect(page.locator("#selection-count")).toContainText("۱ ماده");
  await expect(page.locator("#tray")).toContainText("گوجه");
});

test("select all and clear controls update every visible ingredient", async ({ page }) => {
  const chips = page.locator("#ingredients .chip[data-id]");
  const selectAll = page.locator("#select-all");

  await selectAll.click();
  await expect(page.locator("#ingredients .chip[aria-pressed='true']")).toHaveCount(await chips.count());
  await expect(page.locator("#tray")).toBeVisible();

  await selectAll.click();
  await expect(page.locator("#ingredients .chip[aria-pressed='true']")).toHaveCount(0);

  await page.locator('.chip[data-id="egg"]').click();
  await page.locator("#clear-selection").click();
  await expect(page.locator("#ingredients .chip[data-id='egg']")).toHaveAttribute("aria-pressed", "false");
  await expect(page.locator("#tray")).toBeHidden();
});

test("the kitchen hero has an active offline CSS 3D scene and motion", async ({ page }) => {
  await page.emulateMedia({ reducedMotion: "no-preference" });
  const scene = page.locator("#kitchen-scene");
  await expect(scene).toBeVisible();
  await expect(scene.locator(".scene-bowl")).toBeVisible();
  await expect(scene.locator(".scene-produce")).toHaveCount(2);

  const animation = await scene.locator(".scene-bowl").evaluate(element => ({
    name: getComputedStyle(element).animationName,
    duration: getComputedStyle(element).animationDuration,
    transformStyle: getComputedStyle(element).transformStyle
  }));
  expect(animation.name).toBe("scene-bowl-float");
  expect(animation.duration).not.toBe("0s");
  expect(animation.transformStyle).toBe("preserve-3d");
  await expect(scene.locator(".scene-steam")).toHaveCount(3);
});

test("all protein ingredients have icons and respond to actual touchscreen taps", async ({ page }) => {
  async function tap(locator) {
    await expect(locator).toBeVisible();
    await locator.evaluate(element => element.scrollIntoView({ block: "center", behavior: "instant" }));
    const box = await locator.boundingBox();
    expect(box, "ingredient control must have a visible hit area").not.toBeNull();
    const point = { x: box.x + box.width / 2, y: box.y + box.height / 2 };
    const hit = await page.evaluate(({ x, y }) => {
      const target = document.elementFromPoint(x, y);
      return Boolean(target && (target.matches(".chip[data-id]") || target.closest(".chip[data-id]")));
    }, point);
    expect(hit, "touch point must land on the ingredient button, not an overlay").toBe(true);
    await page.touchscreen.tap(point.x, point.y);
  }

  const ids = [
    "egg", "chicken", "beef", "minced", "fish", "tuna", "shrimp",
    "sausage", "lentil", "chickpea", "bean", "mung", "splitpea", "fava"
  ];
  const chips = page.locator("#ingredients .chip[data-id]");
  await expect(chips).toHaveCount(14);

  const emojiTexts = await chips.locator(".chip-emoji").allTextContents();
  expect(emojiTexts).toHaveLength(14);
  expect(emojiTexts.every(value => value.trim().length > 0)).toBe(true);
  await expect(chips.first().locator(".chip-emoji")).toHaveCSS(
    "font-family",
    /Apple Color Emoji|Segoe UI Emoji|Noto Color Emoji/
  );

  for (const [index, id] of ids.entries()) {
    const chip = page.locator(`.chip[data-id="${id}"]`);
    await expect(chip).toHaveAttribute("aria-pressed", "false");
    await tap(chip);
    await expect(chip).toHaveAttribute("aria-pressed", "true");
    const count = String(index + 1).split("").map(digit => "۰۱۲۳۴۵۶۷۸۹"[Number(digit)]).join("");
    await expect(page.locator("#selection-count")).toContainText(count);
  }

  await expect(page.locator("#selection-count")).toContainText("۱۴ ماده");
  for (const id of [...ids].reverse()) {
    const chip = page.locator(`.chip[data-id="${id}"]`);
    await tap(chip);
    await expect(chip).toHaveAttribute("aria-pressed", "false");
  }
  await expect(page.locator("#selection-count")).toContainText("هنوز ماده‌ای انتخاب نشده");
  await expect(page.locator("#tray")).toBeHidden();
});
