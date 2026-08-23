# 📋 Plan de Desarrollo - Markdown Drop v1.4

*Versión anterior: 1.3*
*Fecha de inicio: 2024-08-22*
*Objetivo: Llevar Markdown Drop al siguiente nivel con UI mejorada, más formatos y optimizaciones*

---

## 🎯 Objetivos de la Versión 1.4

### 📌 Metas Principales
- [ ] **Interfaz de Usuario Mejorada**: Panel de configuración nativo, previsualización en tiempo real
- [ ] **Soporte para Más Formatos**: RTF, EPUB, y archivos de texto enriquecido
- [ ] **Exportación Avanzada**: Exportar a PDF, DOCX, y otros formatos
- [ ] **Optimización de Rendimiento**: Procesamiento más rápido y eficiente
- [ ] **Características de Productividad**: Búsqueda, historial, y gestión de favoritos

### 📈 Métricas Objetivo
| Métrica | v1.3 | v1.4 Objetivo | Crecimiento |
|---------|------|--------------|------------|
| Archivos Swift | 25 | 35+ | +40% |
| Líneas de código | ~7,021 | 10,000+ | +42% |
| Tests | 173 | 220+ | +27% |
| Cobertura | ~82% | 85%+ | +3% |
| Commits | 11 | 20+ | +82% |
| Funcionalidades | 15 | 25+ | +67% |

---

## 🗂️ Backlog de Tareas v1.4

### 🔴 Prioridad Alta (4 tareas) - **Críticas para v1.4**

| ID | Tarea | Descripción | Dependencias | Estimado | Prioridad |
|----|-------|-------------|--------------|----------|-----------|
| **DAY-001** | Panel de Configuración | Crear UI nativa para configuración de OCR, imagen, exportación | Ninguna | 3h | 🔴 Alta |
| **DAY-002** | Previsualización en Tiempo Real | Mostrar Markdown generado mientras se procesa | DAY-001 | 2.5h | 🔴 Alta |
| **DAY-003** | Soporte para RTF | Parser para Rich Text Format | Ninguna | 2h | 🔴 Alta |
| **DAY-004** | Gestión de Historial | Guardar historial de conversiones recientes | Ninguna | 2h | 🔴 Alta |

### 🟡 Prioridad Media (5 tareas) - **Mejoras significativas**

| ID | Tarea | Descripción | Dependencias | Estimado | Prioridad |
|----|-------|-------------|--------------|----------|-----------|
| **DAY-005** | Exportar a PDF | Generar PDF a partir de Markdown | DAY-001 | 2.5h | 🟡 Media |
| **DAY-006** | Exportar a DOCX | Crear documentos Word desde Markdown | DAY-001 | 3h | 🟡 Media |
| **DAY-007** | Soporte para EPUB | Parser para libros electrónicos | Ninguna | 3h | 🟡 Media |
| **DAY-008** | Búsqueda de Contenido | Buscar en todos los documentos cargados | DAY-004 | 2h | 🟡 Media |
| **DAY-009** | Sistema de Favoritos | Marcar documentos como favoritos | DAY-004 | 1.5h | 🟡 Media |

### 🟢 Prioridad Baja (4 tareas) - **Mejoras y extras**

| ID | Tarea | Descripción | Dependencias | Estimado | Prioridad |
|----|-------|-------------|--------------|----------|-----------|
| **DAY-010** | Optimización de Imágenes | Reducir tamaño de imágenes antes de OCR | Ninguna | 2h | 🟢 Baja |
| **DAY-011** | Procesamiento en Segundo Plano | Mover OCR a background queue | Ninguna | 2h | 🟢 Baja |
| **DAY-012** | Notificaciones | Notificaciones nativas para eventos importantes | Ninguna | 1.5h | 🟢 Baja |
| **DAY-013** | Tema Oscuro | Soporte para modo oscuro nativo | Ninguna | 2h | 🟢 Baja |

---

## 📅 Cronograma Estimado

### Semana 1: Fundamentos de v1.4
- **Día 1-2**: DAY-001 (Panel de Configuración)
- **Día 3**: DAY-002 (Previsualización en Tiempo Real)
- **Día 4**: DAY-003 (Soporte para RTF)
- **Día 5**: DAY-004 (Gestión de Historial)

### Semana 2: Exportación y Formatos
- **Día 6-7**: DAY-005 (Exportar a PDF)
- **Día 8-9**: DAY-006 (Exportar a DOCX)
- **Día 10**: DAY-007 (Soporte para EPUB)

### Semana 3: Características de Productividad
- **Día 11**: DAY-008 (Búsqueda de Contenido)
- **Día 12**: DAY-009 (Sistema de Favoritos)
- **Día 13-14**: DAY-010 (Optimización de Imágenes)
- **Día 15**: DAY-011 (Procesamiento en Segundo Plano)

### Semana 4: Toques Finales
- **Día 16**: DAY-012 (Notificaciones)
- **Día 17**: DAY-013 (Tema Oscuro)
- **Día 18-20**: Testing, documentación y release

**Duración total estimada**: ~20 días (4 semanas)
**Esfuerzo total estimado**: ~40 horas

---

## 🎨 Detalles de Tareas

### 🔴 Prioridad Alta

#### DAY-001: Panel de Configuración
**Objetivo**: Crear una interfaz de usuario nativa para configurar todas las opciones de Markdown Drop.

**Requisitos**:
- [ ] Pestaña de Configuración de OCR (presets, idiomas, corrección)
- [ ] Pestaña de Procesamiento de Imágenes (presets, filtros personalizados)
- [ ] Pestaña de Exportación (formato por defecto, carpeta de destino)
- [ ] Pestaña General (tema, notificaciones, comportamiento)
- [ ] Persistencia de configuración
- [ ] Validación de entrada

**Archivos a crear/modificar**:
- `Sources/Views/SettingsView.swift` (nuevo)
- `Sources/Views/SettingsTabView.swift` (nuevo)
- `Sources/ViewModels/SettingsViewModel.swift` (nuevo)
- `Sources/App/MarkdownDropApp.swift` (modificar: añadir Settings)

**Tests**: 15+ nuevos tests

**Métricas**: +4 archivos, +~800 líneas

---

#### DAY-002: Previsualización en Tiempo Real
**Objetivo**: Mostrar el Markdown generado en tiempo real mientras se procesan los archivos.

**Requisitos**:
- [ ] Vista de previsualización con sintaxis destacada
- [ ] Actualización en tiempo real durante el procesamiento
- [ ] Resaltado de sintaxis Markdown (headings, código, listas)
- [ ] Modo de solo lectura
- [ ] Copiar previsualización al portapapeles

**Archivos a crear/modificar**:
- `Sources/Views/PreviewView.swift` (modificar)
- `Sources/Views/MarkdownPreview.swift` (nuevo)
- `Sources/Utilities/MarkdownHighlighter.swift` (nuevo)

**Tests**: 10+ nuevos tests

**Métricas**: +3 archivos, +~600 líneas

---

#### DAY-003: Soporte para RTF
**Objetivo**: Implementar parser para archivos Rich Text Format.

**Requisitos**:
- [ ] Parser para formato RTF
- [ ] Extracción de texto con formato
- [ ] Detección de negritas, cursivas, subrayados
- [ ] Conversión de listas y tablas
- [ ] Manejo de imágenes incrustadas

**Archivos a crear/modificar**:
- `Sources/Services/Parsers/RTFParser.swift` (nuevo)
- `Sources/Services/ParserRegistry.swift` (modificar: registrar RTFParser)
- `Tests/RTFParserTests.swift` (nuevo)

**Tests**: 15+ nuevos tests

**Métricas**: +2 archivos, +~500 líneas

---

#### DAY-004: Gestión de Historial
**Objetivo**: Implementar sistema de historial para conversiones recientes.

**Requisitos**:
- [ ] Almacenar últimas 50 conversiones
- [ ] Mostrar historial en lista
- [ ] Re-procesar documentos del historial
- [ ] Eliminar entradas del historial
- [ ] Búsqueda en historial
- [ ] Persistencia en UserDefaults o archivo

**Archivos a crear/modificar**:
- `Sources/Models/HistoryItem.swift` (nuevo)
- `Sources/Services/HistoryManager.swift` (nuevo)
- `Sources/Views/HistoryView.swift` (nuevo)
- `Sources/ViewModels/DocumentViewModel.swift` (modificar)

**Tests**: 12+ nuevos tests

**Métricas**: +4 archivos, +~700 líneas

---

### 🟡 Prioridad Media

#### DAY-005: Exportar a PDF
**Objetivo**: Generar archivos PDF a partir del Markdown convertido.

**Requisitos**:
- [ ] Conversión de Markdown a PDF
- [ ] Estilos básicos (fuentes, colores)
- [ ] Soporte para tablas
- [ ] Soporte para código con resaltado
- [ ] Opción de tamaño de página (A4, Letter)
- [ ] Opción de orientación (vertical, horizontal)

**Archivos a crear/modificar**:
- `Sources/Services/Export/PDFExporter.swift` (nuevo)
- `Sources/ViewModels/DocumentViewModel.swift` (modificar: añadir exportación PDF)
- `Sources/Views/ContentView.swift` (modificar: añadir opción PDF)

**Tests**: 10+ nuevos tests

**Métricas**: +3 archivos, +~600 líneas

---

#### DAY-006: Exportar a DOCX
**Objetivo**: Crear documentos Word (.docx) desde Markdown.

**Requisitos**:
- [ ] Generación de archivos DOCX
- [ ] Estructuras: párrafos, headings, listas
- [ ] Tablas con formato
- [ ] Bloques de código
- [ ] Estilos básicos

**Archivos a crear/modificar**:
- `Sources/Services/Export/DOCXExporter.swift` (nuevo)
- `Sources/ViewModels/DocumentViewModel.swift` (modificar)
- `Sources/Views/ContentView.swift` (modificar)

**Tests**: 10+ nuevos tests

**Métricas**: +3 archivos, +~800 líneas

**Nota**: Requiere creación de ZIP con estructura Office Open XML

---

#### DAY-007: Soporte para EPUB
**Objetivo**: Parser para libros electrónicos en formato EPUB.

**Requisitos**:
- [ ] Extracción de texto de archivos EPUB
- [ ] Manejo de capítulos
- [ ] Preservación de estructura (títulos, subtítulos)
- [ ] Extracción de metadatos (autor, título)
- [ ] Manejo de imágenes incrustadas

**Archivos a crear/modificar**:
- `Sources/Services/Parsers/EPUBParser.swift` (nuevo)
- `Sources/Services/ParserRegistry.swift` (modificar)
- `Tests/EPUBParserTests.swift` (nuevo)

**Tests**: 10+ nuevos tests

**Métricas**: +2 archivos, +~600 líneas

**Nota**: EPUB es un ZIP con estructura específica, similar a DOCX

---

#### DAY-008: Búsqueda de Contenido
**Objetivo**: Implementar búsqueda en todos los documentos cargados.

**Requisitos**:
- [ ] Búsqueda por texto en todos los documentos
- [ ] Resaltado de resultados
- [ ] Navegación entre resultados
- [ ] Filtros (sensibilidad a mayúsculas, palabras completas)
- [ ] Reemplazo de texto

**Archivos a crear/modificar**:
- `Sources/Services/SearchManager.swift` (nuevo)
- `Sources/Views/SearchView.swift` (nuevo)
- `Sources/Views/ContentView.swift` (modificar)

**Tests**: 10+ nuevos tests

**Métricas**: +3 archivos, +~500 líneas

---

#### DAY-009: Sistema de Favoritos
**Objetivo**: Permitir marcar documentos como favoritos para acceso rápido.

**Requisitos**:
- [ ] Marcar/desmarcar documentos como favoritos
- [ ] Lista de favoritos con acceso rápido
- [ ] Persistencia de favoritos
- [ ] Ordenación de favoritos
- [ ] Exportación de favoritos

**Archivos a crear/modificar**:
- `Sources/Models/FavoriteItem.swift` (nuevo)
- `Sources/Services/FavoritesManager.swift` (nuevo)
- `Sources/Views/FavoritesView.swift` (nuevo)
- `Sources/Views/ContentView.swift` (modificar)

**Tests**: 8+ nuevos tests

**Métricas**: +3 archivos, +~400 líneas

---

### 🟢 Prioridad Baja

#### DAY-010: Optimización de Imágenes
**Objetivo**: Optimizar el procesamiento de imágenes para OCR.

**Requisitos**:
- [ ] Redimensionamiento automático de imágenes grandes
- [ ] Compresión de imágenes sin pérdida de calidad
- [ ] Rotación automática basada en EXIF
- [ ] Recorte de bordes vacíos
- [ ] Detección de orientación

**Archivos a crear/modificar**:
- `Sources/Services/ImageProcessing/ImageOptimizer.swift` (nuevo)
- `Sources/Services/Parsers/ImageParser.swift` (modificar)

**Tests**: 10+ nuevos tests

**Métricas**: +2 archivos, +~400 líneas

---

#### DAY-011: Procesamiento en Segundo Plano
**Objetivo**: Mover el procesamiento pesado a background queues.

**Requisitos**:
- [ ] Uso de DispatchQueue.global() para OCR
- [ ] Progress reporting en background
- [ ] Cancelación segura de tareas en background
- [ ] Priorización de tareas
- [ ] Límite de tareas concurrentes

**Archivos a crear/modificar**:
- `Sources/Services/BackgroundProcessor.swift` (nuevo)
- `Sources/ViewModels/DocumentViewModel.swift` (modificar)

**Tests**: 8+ nuevos tests

**Métricas**: +2 archivos, +~300 líneas

---

#### DAY-012: Notificaciones
**Objetivo**: Notificaciones nativas para eventos importantes.

**Requisitos**:
- [ ] Notificaciones de sistema para procesamiento completado
- [ ] Notificaciones de error
- [ ] Configuración de notificaciones (habilitar/deshabilitar)
- [ ] Sonidos de notificación
- [ ] Notificaciones con acciones (abrir documento)

**Archivos a crear/modificar**:
- `Sources/Services/NotificationManager.swift` (nuevo)
- `Sources/ViewModels/SettingsViewModel.swift` (modificar)
- `Sources/App/MarkdownDropApp.swift` (modificar)

**Tests**: 5+ nuevos tests

**Métricas**: +2 archivos, +~200 líneas

---

#### DAY-013: Tema Oscuro
**Objetivo**: Soporte completo para modo oscuro nativo.

**Requisitos**:
- [ ] Detección automática de preferencia del sistema
- [ ] Tema oscuro para toda la UI
- [ ] Colores adaptativos
- [ ] Iconos adaptativos
- [ ] Transiciones suaves entre temas

**Archivos a crear/modificar**:
- `Sources/Utilities/ThemeManager.swift` (nuevo)
- `Sources/Views/*` (modificar: añadir soporte tema oscuro)
- `Sources/App/MarkdownDropApp.swift` (modificar)

**Tests**: 5+ nuevos tests

**Métricas**: +2 archivos, +~300 líneas

---

## 📊 Resumen de Impacto

### Archivos Nuevos (v1.4)
| Categoría | Cantidad | Líneas estimadas |
|-----------|----------|-----------------|
| Views | 8 | ~2,500 |
| ViewModels | 4 | ~1,200 |
| Models | 4 | ~500 |
| Services | 8 | ~3,000 |
| Tests | 10 | ~1,800 |
| **Total** | **34** | **~9,000** |

### Archivos Modificados
| Archivo | Cambios estimados |
|--------|------------------|
| `MarkdownDropApp.swift` | +200 líneas |
| `DocumentViewModel.swift` | +300 líneas |
| `ContentView.swift` | +400 líneas |
| `ParserRegistry.swift` | +100 líneas |
| **Total** | **~1,000 líneas** |

### Tests Nuevos
- **Cantidad**: 85+ nuevos tests
- **Cobertura adicional**: +3%
- **Tipos**: Unit tests, integration tests, UI tests

---

## 🎯 Dependencias entre Tareas

```mermaid
graph TD
    DAY-001[DAY-001: Panel de Configuración] --> DAY-002[DAY-002: Previsualización]
    DAY-001 --> DAY-005[DAY-005: Exportar a PDF]
    DAY-001 --> DAY-006[DAY-006: Exportar a DOCX]
    DAY-004[DAY-004: Gestión de Historial] --> DAY-008[DAY-008: Búsqueda]
    DAY-004 --> DAY-009[DAY-009: Favoritos]
    DAY-002 --> DAY-005
    DAY-002 --> DAY-006
```

---

## ✅ Criterios de Aceptación para v1.4

### Para cada tarea:
- [ ] Código sigue Swift API Design Guidelines
- [ ] Tests con cobertura >80% para nuevo código
- [ ] Documentación actualizada
- [ ] Compatible con macOS 12+ (Apple Silicon)
- [ ] Respetar App Sandbox y permisos
- [ ] No dependencias externas
- [ ] Build sin warnings

### Para la versión completa:
- [ ] Todas las tareas de prioridad alta completadas
- [ ] Al menos 75% de las tareas de prioridad media completadas
- [ ] Cobertura de tests >85%
- [ ] 0 errores críticos
- [ ] Documentación completa
- [ ] Release notes actualizados

---

## 📝 Release Notes (Borrador)

### Markdown Drop v1.4 - Next Generation

**Nuevas Funcionalidades**:
- ✨ **Panel de Configuración**: Configura OCR, procesamiento de imágenes y exportación desde una UI nativa
- 👁️ **Previsualización en Tiempo Real**: Ve el Markdown generado mientras procesas tus documentos
- 📄 **Soporte para RTF y EPUB**: Convierte más formatos a Markdown
- 💾 **Historial y Favoritos**: Gestión mejorada de tus conversiones
- 📤 **Exportación a PDF y DOCX**: Comparte tus documentos en más formatos

**Mejoras**:
- ⚡ Optimización de rendimiento para imágenes grandes
- 🎨 Soporte para tema oscuro nativo
- 🔔 Notificaciones para eventos importantes
- 🔍 Búsqueda en todos los documentos

**Correcciones**:
- (Se añadirán durante el desarrollo)

---

## 🚀 Siguientes Pasos

1. **Revisar y aprobar este plan**
2. **Priorizar tareas** (¿Alguna tarea debe moverse de prioridad?)
3. **Asignar recursos** (¿Quién trabajará en qué?)
4. **Configurar entorno de desarrollo**
5. **Empezar con DAY-001** (Panel de Configuración)

---

## 📌 Notas Adicionales

### Riesgos Potenciales
1. **DOCX Export**: Requiere manejo de ZIP y XML, puede ser complejo
2. **EPUB Parser**: Formato complejo con múltiples archivos internos
3. **PDF Export**: Requiere librerías o implementación custom de rendering
4. **Tema Oscuro**: Requiere testing en múltiples versiones de macOS

### Oportunidades de Optimización
1. **Caching**: Cachear resultados de OCR para archivos ya procesados
2. **Incremental Processing**: Procesar archivos grandes en chunks
3. **Machine Learning**: Usar Core ML para mejorar detección de estructura

### Decisiones de Arquitectura
1. **PDF Export**: Usar PDFKit para generación nativa
2. **DOCX Export**: Crear ZIP manualmente con estructura Office Open XML
3. **EPUB Parser**: Usar ZIPFoundation si está permitido, sino implementación custom
4. **Tema Oscuro**: Usar `@Environment(\.colorScheme)` de SwiftUI

---

**Estado**: ⏳ Pendiente de aprobación
**Próxima acción**: Revisar y aprobar plan, luego iniciar DAY-001

---

*Documento generado: 2024-08-22*
*Versión del plan: 1.0*
