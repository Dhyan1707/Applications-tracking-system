import { expect, test } from "@playwright/test";

test.describe("Phase 1 Private Access & Login Security", () => {
  test("unauthenticated visitors are redirected to /login and never see sign-up", async ({
    page,
  }) => {
    await page.goto("/dashboard");
    await expect(page).toHaveURL(/\/login/);
    await expect(page.getByText("JCPL TalentHub")).toBeVisible();
    await expect(page.getByText("Restricted Internal System")).toBeVisible();
    await expect(page.getByRole("button", { name: /sign up/i })).toHaveCount(0);
    await expect(page.getByRole("link", { name: /sign up/i })).toHaveCount(0);
  });

  test("robots.txt disallows all search indexing", async ({ request }) => {
    const res = await request.get("/robots.txt");
    expect(res.ok()).toBeTruthy();
    const body = await res.text();
    expect(body).toContain("Disallow: /");
  });
});
