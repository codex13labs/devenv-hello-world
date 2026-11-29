# Application screenshot manifest

These images were captured by the isolated Chromium acceptance suite in the
same commit that introduced this manifest. They are original, full-resolution
project assets intended for the Codex 13 publication.

## Capture environment

- implementation baseline: `v0.1.0-rc.1` /
  `5b4ce11bedb51ba9b71fdf48106c74fbb96c656e`
- capture source: E1.2 commit
  `d31ee4c4a995f545caf36058cc31e9dd3d1ac13d`; the PNG blobs were unchanged by
  the remaining E1.2 work, its squash merge, and the later CI-action updates
- publication revision: annotated, signed `v0.1.0-rc.2`; verify the exact peeled
  commit and image blob inventory from the reference-baseline review package
- browser runner: Playwright `1.64.1`, Chromium from the digest-pinned Noble image
- application: Node.js `v26.13.1`, Fastify `5.12.8`, MySQL `8.4.8`
- desktop viewport: `1440 × 1024`; full-page output: `1440 × 1250`
- mobile viewport: `390 × 844`; full-page output: `390 × 1710`
- color scheme and locale: light, `en-US`
- capture workflow: `task test:browser`
- data safety: isolated database volume; no host name, account, path, token, or key
  is rendered

The counter values and local clock are authentic runtime values. The runner
starts with a fresh isolated database and removes its containers, network,
volumes, dependency volume, and project image after the suite.

## Publication captions

| ID      | File                               | English caption                                                                    | Polish caption                                                                             |
| ------- | ---------------------------------- | ---------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------ |
| APP-S01 | `APP-S01-initial-playground.png`   | The working playground after the application and MySQL become ready.               | Działający playground po osiągnięciu gotowości przez aplikację i MySQL.                    |
| APP-S02 | `APP-S02-runtime-readiness.png`    | Live readiness, persistent data, and real runtime information in one view.         | Gotowość usług, trwałe dane i rzeczywiste informacje o runtime w jednym widoku.            |
| APP-S03 | `APP-S03-counter-before.png`       | The persistent counter before the learner's first increment.                       | Trwały licznik przed pierwszym zwiększeniem wartości przez osobę uczącą się.               |
| APP-S04 | `APP-S04-counter-after.png`        | The database-backed counter immediately after an increment.                        | Licznik zapisany w bazie bezpośrednio po zwiększeniu wartości.                             |
| APP-S05 | `APP-S05-counter-persisted.png`    | The incremented value remains after a browser reload.                              | Zwiększona wartość pozostaje widoczna po przeładowaniu przeglądarki.                       |
| APP-S06 | `APP-S06-database-unavailable.png` | Fastify stays alive while the UI accurately reports a MySQL outage.                | Fastify nadal działa, a interfejs poprawnie informuje o niedostępności MySQL.              |
| APP-S07 | `APP-S07-database-recovery.png`    | Readiness and the persistent counter return after MySQL recovery.                  | Gotowość i trwały licznik wracają po odzyskaniu działania przez MySQL.                     |
| APP-S08 | `APP-S08-mobile.png`               | The same learning playground in a representative 390-pixel mobile viewport.        | Ten sam playground edukacyjny w reprezentatywnym widoku mobilnym o szerokości 390 pikseli. |
| APP-S09 | `APP-S09-keyboard-focus.png`       | Visible keyboard focus exposes the skip link before the main interactive controls. | Widoczny fokus klawiatury ujawnia odnośnik pomijający przed głównymi kontrolkami.          |

## Verification notes

The suite also verifies application and database readiness, counter increment
and reload persistence, a failed counter response, loss and recovery of browser
network connectivity, database outage and recovery, mobile stacking, keyboard
focus, and WCAG 2.0/2.1 A/AA rules through axe-core. Automated accessibility
testing complements rather than replaces the manual screen-reader and VS Code
acceptance steps.
