# Prototype Instructions

Run the local server yourself and open the preview in the browser available to this environment. Do not give the user server-start instructions when you can run it.

Before making substantial visual changes, use the Product Design plugin's `get-context` skill when the visual source is unclear or no longer matches the current goal. When the user gives durable prototype-specific design feedback, preferences, or decisions, record them in `AGENTS.md`.

When implementing from a selected generated mock, treat that image as the source of truth for layout, component anatomy, density, spacing, color, typography, visible content, and hierarchy.

Build app UI in `src/`. Keep `.openai/hosting.json`, `worker/index.js`, `scripts/prepare-sites-build.mjs`, and `tests/sites-worker.test.mjs` intact so the same local prototype can be handed to Sites. Before a Sites handoff, run `npm run build` and `npm run test:sites`; the build must leave `dist/client/index.html`, `dist/server/index.js`, and `dist/.openai/hosting.json`.

## Selected design and scope

- The approved ImageGen concept is 奶油风扇精灵. Public character preview: `../docs/images/skins.png`. A local `design/reference.png` may exist; private design iteration captures are not included in public source.
- Preserve the warm ivory and sage palette, clay tabletop fan, stationary face, separately rotating blades, and compact resource popover.
- Current deliverable is an interactive frontend design prototype with clearly labelled simulated resource data. It does not read host metrics or control hardware fans.
- Hover reveals the resource panel; clicking the character or pin fixes it open. Support keyboard access and reduced motion.
