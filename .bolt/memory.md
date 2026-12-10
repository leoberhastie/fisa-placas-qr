# Project memory

## Product intent & audience

- **Domain:** Plate production tracking system (Mexican context: "producciones", "placas", "reoperaciones", "recuperaciones").
- **Audience:** Three roles with distinct permissions — Admin (full CRUD), Operator (register operations only), Manager (view stats only).
- **Goal:** Track production plates through processes (Impresion, Sticker, Brotech, Blanking, Embossing) with real persistence.

## Brand personality & voice

- Spanish-language UI and domain terms throughout.
- Production names follow format `CONSECUTIVO-ESTADO-AÑO` (e.g. `1-Nuevo Leon-2026`).
- "Indefinida" is a permanent special production.

## Visual design & UX direction

- **Stack:** Vite + React + JSX, Tailwind CSS, Lucide React icons, `@/` path alias → `src/`.
- **Post-login flow:** Modal forces production selection + operator/manager name entry before app access.
- **Screens:** Production management, Reoperations, Boxes, History, Manager Dashboard, Reports, Settings, QR Reader — all connected to real DB data scoped to active production.
- **Settings page** displays operator/manager name from session context.
- **Camera-permission help pattern:** QR screens show a collapsible help block ("¿No aparece el aviso para permitir la cámara?") with auto-detected app URL + "Copiar" button, Chrome flags steps, secure-context notice.

## Decisions, constraints & rationale

- **Database:** Supabase — 7 tables: `productions`, `placas`, `reoperaciones`, `recuperaciones`, `historial_operaciones`, `importaciones` (+ procesos as enum/constants). RLS enabled; data survives reloads.
- **Uniqueness rule:** `(produccion_id, serie, posicion)` unique — a serie may have DELANTERA and TRASERA plates but no duplicates.
- **All records belong to a production** via `produccion_id` FK.
- **Phase 2 complete:** DB schema, types, services, production UI, post-login modal, and all screens wired to real data.
- **Camera-permission fallback (implemented):** QR screens and user manual document Chrome flag flow (`chrome://flags/#unsafely-treat-insecure-origin-as-secure`). Reusable help component; Firefox/Safari unsupported for workaround.
- **Planned: physical barcode/QR scanner support (HID keyboard mode).** Scanners act as keyboards (fast typing + Enter suffix). Implementation approach agreed: global keyboard listener in Lector QR and Completado QR screens feeding scanned content through the existing camera pipeline (`parseQrContent` → plate lookup → reoperación/recuperación registration, with beep + vibration confirmation); active even when manual mode is visible; no DB changes needed; works over plain HTTP; note to be added to user manual. Not yet implemented.
- **Build status:** Typecheck and build pass clean.

## Open questions & assumptions

- **Next phase (not yet started):** Real Excel import, real QR code reading, manual series registration, report export to PDF/Excel, physical scanner integration (pending user confirmation to implement).
- Excel import, QR scanning currently have UI but may use placeholder/mock logic.
- Assumption: Supabase project/credentials configured in environment.
- Assumption: deployments may run over plain HTTP on LAN; Chrome is primary browser (camera-permission guidance assumes this).