// @ts-check
const eslint = require("@eslint/js");
const tseslint = require("typescript-eslint");
const angular = require("angular-eslint");

module.exports = tseslint.config(
  {
    // Global ignores (replaces .eslintignore)
    ignores: [
      "dist/",
      "build/",
      "coverage/",
      "playwright-report/",
      "node_modules/",
      "**/*.min.js",
      // Reference design-system kit HTMLs (not Angular templates — bare
      // <label>/<button> markup, no live behaviour). Shipped as static
      // assets at runtime; not eslint-relevant.
      "src/assets/design-system/**",
    ],
  },
  {
    files: ["**/*.ts"],
    extends: [
      eslint.configs.recommended,
      ...tseslint.configs.recommended,
      ...tseslint.configs.stylistic,
      ...angular.configs.tsRecommended,
    ],
    processor: angular.processInlineTemplates,
    rules: {
      "@angular-eslint/directive-selector": [
        "error",
        {
          type: "attribute",
          prefix: "app",
          style: "camelCase",
        },
      ],
      "@angular-eslint/component-selector": [
        "error",
        {
          type: "element",
          prefix: "app",
          style: "kebab-case",
        },
      ],
      // Allow the conventional `_foo` prefix for intentionally-unused
      // identifiers (variadic-args shims, placeholder CVA callbacks, etc).
      "@typescript-eslint/no-unused-vars": [
        "error",
        {
          argsIgnorePattern: "^_",
          varsIgnorePattern: "^_",
          caughtErrorsIgnorePattern: "^_",
          destructuredArrayIgnorePattern: "^_",
        },
      ],
      "no-console": "error",
      // TS file budget (counterpart of the 8/12 kB SCSS budget): split the
      // file, never raise the budget. Legacy offenders are frozen at their
      // 2026-06 size in a dedicated block below — shrink-only.
      "max-lines": [
        "error",
        { max: 600, skipBlankLines: false, skipComments: false },
      ],
      "no-restricted-imports": [
        "error",
        {
          paths: [
            {
              name: "@angular/material",
              message:
                "Gebruik het project design system met Angular CDK en @lucide/angular in plaats van Angular Material.",
            },
          ],
          patterns: [
            {
              group: ["@angular/material/*"],
              message:
                "Gebruik het project design system met Angular CDK en @lucide/angular in plaats van Angular Material.",
            },
          ],
        },
      ],
    },
  },
  {
    files: ["**/*.spec.ts", "e2e/**/*.ts", "src/app/services/dev-logger.service.ts"],
    rules: {
      "no-console": "off",
    },
  },
  {
    // Test and e2e files are exempt from the source-file budget.
    files: ["**/*.spec.ts", "e2e/**/*.ts"],
    rules: {
      "max-lines": "off",
    },
  },
  {
    // Stale test-pattern guards (feature 187 retro). These turn soft TESTING.md
    // rules into build-failing checks so a known-wrong idiom can't recur.
    files: ["**/*.spec.ts", "e2e/**/*.ts"],
    rules: {
      "no-restricted-syntax": [
        "error",
        {
          // Deprecated since Angular 20 — flush effects in tests with TestBed.tick().
          selector:
            "MemberExpression[object.name='TestBed'][property.name='flushEffects']",
          message:
            "TestBed.flushEffects() is deprecated — use TestBed.tick() to flush effect()s in tests (docs/reference/TESTING.md).",
        },
        {
          // Playwright has no :has-text() CSS pseudo — use locator(sel, { hasText }).
          selector: "Literal[value=/:has-text\\(/]",
          message:
            "Playwright does not support the :has-text() pseudo-selector — use locator(sel, { hasText: '...' }) (docs/reference/TESTING.md).",
        },
        {
          // Same, written as a template literal.
          selector: "TemplateElement[value.raw=/:has-text\\(/]",
          message:
            "Playwright does not support the :has-text() pseudo-selector — use locator(sel, { hasText: '...' }) (docs/reference/TESTING.md).",
        },
      ],
    },
  },
  {
    // Frozen budgets for files that exceeded 600 lines when the budget was
    // introduced (2026-06-12). These caps may ONLY go down: when you touch
    // one of these files, extract something and lower its cap — never raise it.
    // (games.component.ts retired its override in feature 187: the view-filter
    // store extraction brought it under the default 600 rule. referee.service.ts
    // retired its override 2026-06-13: deleting 14 dead sub-resource methods —
    // never-called REST passthroughs superseded by the nested-save Referee DTO —
    // brought it to 532 lines.)
    files: ["src/app/services/tour.service.ts"],
    rules: { "max-lines": ["error", { max: 800 }] },
  },
  {
    files: ["src/app/referees/referee-dialog/referee-dialog.component.ts"],
    rules: { "max-lines": ["error", { max: 728 }] },
  },
  {
    files: ["src/app/games/games.service.ts"],
    rules: { "max-lines": ["error", { max: 660 }] },
  },
  {
    files: ["**/*.html"],
    extends: [
      ...angular.configs.templateRecommended,
      ...angular.configs.templateAccessibility,
    ],
    rules: {},
  }
);
