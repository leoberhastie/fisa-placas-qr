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
- **Settings page** displays operator/manager name from session context; includes "Configuración del lector" section with toggle for physical scanner.
- **Camera-permission help pattern:** QR screens show a collapsible help block ("¿No aparece el aviso para permitir la cámara?") with auto-detected app URL + "Copiar" button, Chrome flags steps, secure-context notice.
- **User manual** (in-app) documents workflows incl. physical scanner setup (HID mode, enable in Ajustes, disable when unused).
- **UX reliability principle:** users must see the full list of registered cajas in QR screens — truncation causes distrust (users assume records are missing). Prefer complete, fast-loading lists over capped ones.

## Decisions, constraints & rationale

- **Database:** Supabase — 7 tables: `productions`, `placas`, `reoperaciones`, `recuperaciones`, `historial_operaciones`, `importaciones` (+ procesos as enum/constants). RLS enabled; data survives reloads.
- **Uniqueness rule:** `(produccion_id, serie, posicion)` unique — a serie may have DELANTERA and TRASERA plates but no duplicates.
- **All records belong to a production** via `produccion_id` FK.
- **Supabase row-limit workaround (implemented):** Supabase caps responses at 1,000 rows by default; caja listings in Lector QR, Completado QR, and batch reoperation panel were silently truncated at 1,000. Fixed by rewriting the DB function to aggregate all cajas into a single response (aggregation bypasses the per-response row limit), returning same order, counts, and excluding completed cajas. Works for 2,500+ cajas; pagination only advised if lists grow to tens of thousands.
- **Physical barcode/QR scanner support (implemented):** HID keyboard-mode scanners (fast typing + Enter suffix). Reusable hook feeding scanned content through existing camera pipeline (`parseQrContent` → plate lookup → reoperación/recuperación registration, beep + vibration). Active in Lector QR and Completado QR screens; ignores input when modals/panels open. Gated by opt-in toggle in Settings ("Lector físico (USB/Bluetooth)", off by default, per user request); toggle persists per device, admin-only visibility. No DB changes; works over plain HTTP.
- **Build status:** Typecheck and build pass clean.

## Open questions & assumptions

- **Remaining pending features:** real Excel import, manual series registration, report export to PDF/Excel. Excel import and QR scanning have UI but may still use placeholder/mock logic.
- Assumption: Supabase project/credentials configured in environment.
- Assumption: deployments may run over plain HTTP on LAN; Chrome is primary browser (camera-permission guidance assumes this).
- Toggle-per-device storage mechanism assumed adequate (localStorage/session-style); exact persistence not user-confirmed.
- If caja counts grow to tens of thousands, in-screen pagination may be needed (current single-response approach fine for ~2,500).