# 🎨 Auditoría de Diseño y UX — MarkdownDrop

*Documento generado como parte del plan de trabajo de diseño/UX.*
*Rama: `vibe/diseno-ux-ac0a87`*

---

## 1. Objetivo y alcance

Auditoría heurística de la interfaz actual de MarkdownDrop (v1.2/1.3) para identificar problemas de diseño, usabilidad y accesibilidad antes de la refactorización. Se evalúa el estado actual del código en `Sources/Views/`, `Sources/App/` y `Sources/ViewModels/`.

No se modifica código en esta fase. Sirve de base para las fases 1–8 del plan.

---

## 2. Inventario de pantallas y estados

La aplicación es de **ventana única** con layout propio (no `NavigationSplitView`):

| Pantalla / estado | Ubicación | Estado actual |
|---|---|---|
| Ventana vacía (empty state) | `ContentView.swift` `emptyStateView` | Funcional, visualmente básico |
| Lista de archivos | `ContentView.swift` `filesListView` | `List` simple con `FileRowView` |
| Preview del documento | `ContentView.swift` `PreviewContentView` | Texto monoespaciado en `ScrollView` |
| Procesamiento por lotes | `ContentView.swift` `batchProgressView` | Barra lineal en cabecera |
| Errores | `FileRowView`/`PreviewContentView` inline | Solo texto rojo, sin recuperación |
| Incompatible | `PreviewContentView` `statusMessage` | Icono + texto, sin acción |
| Cabecera | `ContentView.swift` `headerView` | Cabecera propia + toolbar duplicada |
| Split divisor | `SplitView.swift` | Implementación artesanal con `DragGesture` |

---

## 3. Hallazgos por prioridad

### 🔴 Bloqueantes / críticos

1. **Acciones de menú contextual vacías** — `FileRowView` (`ContentView.swift:~336`) define `Button(action: {}) { Label("Copiar ruta"...) }` y `Label("Eliminar", ...)` con `action: {}`. No ejecutan nada. El usuario cree que puede eliminar/copiar ruta pero **no ocurre nada**. Es un fallo funcional de UX.
2. **Duplicación de cabecera y toolbar** — `headerView` contiene botones "Abrir", "Copiar todo", "Procesar todo", menú "…" mientras `toolbarContent` añade copiar/guardar. Dos barras de acciones superpuestas rompen la jerarquía visual y la HIG de macOS (las acciones van en `Toolbar`).
3. **Sin escena `Settings`** — `MarkdownDropApp.swift` no define `Settings { ... }`. La app no tiene preferencias accesibles por ⌘, (estándar de macOS). El `PLAN_v1.4.md` DAY-001 ya lo contempla.
4. **Sin menús/ataajos de app** — No hay `Commands` personalizados. No existen ⌘O, ⌘S, ⌘C, etc. a nivel de app, solo los que genera SwiftUI por defecto.

### 🟠 Mayores

5. **`SplitView` reinventa APIs nativas** — `SplitView.swift` implementa un divisor arrastrable manual. `NavigationSplitView` (macOS 13+, requisito mínimo del paquete) lo da nativo con persistencia y HIG. Código propio a mantener sin valor añadido.
6. **Sin feedback visual de drag-over** — `onDrop(... isTargeted: nil)` ignora el `isTargeted`. El usuario no ve resaltado al arrastrar archivos. La zona de drop no es evidente.
7. **Preview solo texto crudo** — `PreviewContentView` muestra el Markdown en monoespaciado sin opción de ver render. No hay conmutador fuente/render.
8. **Errores no accionables** — Estado `.error(message)` solo muestra texto. Sin "Reintentar" ni "Quitar". El error de lote `errorMessage` se setea pero **nunca se muestra** en la UI (solo se asigna en el ViewModel).
9. **Colores de estado dispersos** — `iconColor`, `statusIndicator`, `statusBadge`, `statusText` repiten el `switch` de `DocumentState` en 3–4 sitios. Sin token central de color semántico → inconsistencia y mantenimiento difícil.
10. **`errorMessage` sin UI** — `DocumentViewModel.errorMessage` se publica pero ningún `View` lo observa. Los errores de import/export son silenciosos.

### 🟡 Menores

11. **Nomenclatura de estado inconsistente** — "Convertido" (lista) vs "Listo" (preview) vs "Procesando..." para el mismo estado. Sin voz/tono unificado.
12. **Sin accesibilidad declarada** — Ningún `accessibilityLabel`/`accessibilityHint` en iconos-botones (`Image(systemName:)` sueltos en toolbar). VoiceOver los anuncia mal.
13. **Textos hardcoded en español** — Sin `Localizable.xcstrings`. Impide EN/FR/DE/IT/PT aunque el OCR ya soporta esos idiomas.
14. **`border` custom en `EdgeBorder`** — Sombrea a la API `View.border` estándar con una extensión que añade complejidad. Las separaciones deberían ser con `Divider()` nativo o `separator` opacity.
15. **Empty state sin atajos** — No muestra "⌘O para abrir" ni formatos soportados de forma visualmente jerárquica.
16. **Progreso de lote sin detalle por archivo** — Solo barra global; el estado por archivo es un `ProgressView` pequeño sin %.
17. **`textSelection` solo en preview** — Correcto, pero la lista no permite selección de nombre con teclado fluida (limitaciones menores).
18. **Sin tema oscuro verificado** — Se usan `Color(.windowBackgroundColor)` etc. (correcto para dark), pero los `Color.gray.opacity(0.2/0.3)` fijos no son adaptativos y se ven mal en dark.

---

## 4. Evaluación heurística (Nielsen)

| Heurística | Estado | Notas |
|---|---|---|
| 1. Visibilidad del estado del sistema | ⚠️ Parcial | Lote sí; error silencioso en ViewModel |
| 2. Lenguaje del sistema real | ✅ Español | Pero solo español, sin i18n |
| 3. Control y libertad | 🔴 Mal | Context menu sin acción; sin "Reintentar"/"Quitar" en error |
| 4. Consistencia y estándares | ⚠️ | Cabecera duplicada vs toolbar; nomenclatura mixta |
| 5. Prevención de errores | ✅ OK | Filtra duplicados, valida tipos |
| 6. Reconocimiento > recordación | ⚠️ | Atajos invisibles; acciones en menú "…" poco descubribles |
| 7. Flexibilidad y eficiencia | ⚠️ | Sin atajos de teclado documentados |
| 8. Estética y minimalismo | ⚠️ | Funcional pero denso; cabecera recargada |
| 9. Recuperación de errores | 🔴 Mal | Sin rutas de recuperación |
| 10. Ayuda y documentación | ⚠️ | README extenso, sin ayuda in-app |

---

## 5. Recomendaciones (mapeadas a fases del plan)

| Hallazgo | Fase | Acción |
|---|---|---|
| 1 (menú vacío) | Fase 3 | Conectar `removeFile`/`copyPath` en `FileRowView` |
| 2 (cabecera duplicada) | Fase 2 | Migrar a `NavigationSplitView` + `Toolbar` único |
| 3 (Settings) | Fase 4 | Añadir `Settings` scene |
| 4 (atajos) | Fase 2 | `Commands` con atajos |
| 5 (SplitView) | Fase 2 | Reemplazar por `NavigationSplitView` |
| 6 (drag-over) | Fase 3 | `isTargeted` feedback |
| 7 (preview) | Fase 3 | Conmutador fuente/render |
| 8/10 (errores) | Fase 3 | Estado de error accionable + banner |
| 9 (tokens) | Fase 1 | `AppDesign.swift` central |
| 11 (microcopy) | Fase 7 | Unificar términos |
| 12 (a11y) | Fase 5 | accessibilityLabel/Hint |
| 13 (i18n) | Fase 5 | String Catalog |
| 18 (dark) | Fase 6 | Colores adaptativos |

---

## 6. Verificación de la auditoría

- **Entorno remoto**: el sandbox no dispone de toolchain Swift ni macOS, por lo que esta auditoría se basa en lectura estática del código (`file:line`) y no en capturas de ejecución.
- Los hallazgos se confirmarán con build/test en macOS real (Fase 8). Lo que no pueda verificarse en remoto se marcará explícitamente.

---

*Fecha de auditoría: parte del plan `vibe/diseno-ux-ac0a87`.*
