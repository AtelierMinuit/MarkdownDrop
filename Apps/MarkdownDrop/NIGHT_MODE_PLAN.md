# 🌙 Markdown Drop - Plan de Trabajo Nocturno (Modo Autónomo)

## 📋 Descripción General

Este documento define el **plan de trabajo autónomo iterativo** para el desarrollo continuo de **Markdown Drop** sin supervisión humana directa. El objetivo es permitir que el agente pueda trabajar de forma independiente, completando tareas pequeñas y verificables en ciclos cortos.

---

## 🎯 Principios del Modo Nocturno

### 1. **Iteraciones Cortas**
- Cada tarea debe completarse en **máximo 2-3 horas de trabajo efectivo**
- Los commits deben ser **atómicos y pequeños**
- Cada iteración debe dejar el código en estado **compilable y funcional**

### 2. **Autonomía**
- Las tareas deben estar **completamente definidas** (sin ambigüedades)
- Las dependencias deben estar **explicitadas**
- Los criterios de aceptación deben ser **objetivos y verificables**

### 3. **Verificabilidad**
- Cada tarea debe incluir **tests automáticos** cuando sea posible
- Las verificaciones deben ser **ejecutables en el sandbox** (sin depender de Xcode)
- El progreso debe ser **trackeable** mediante Git

### 4. **Seguridad**
- **Nunca** se deben introducir secretos o datos privados
- **Nunca** se deben romper funcionalidades existentes
- **Siempre** se deben mantener tests pasando

---

## 📊 Roadmap General

```
Versión 1.0 (MVP) ✅ COMPLETADO
├── TXT Parser
├── HTML Parser
├── UI Básica
└── Guardado/Copia

Versión 1.1 ✅ COMPLETADO
├── PDF Parser
└── DOCX Parser

Versión 1.2 ✅ COMPLETADO
└── OCR (Vision Framework)

Versión 1.3 🔄 EN PROGRESO (Modo Nocturno)
├── Phase A: Preprocesamiento de Imágenes para OCR
│   ├── [ ] Core Image Filters
│   ├── [ ] ImageProcessor Implementations
│   ├── [ ] OCR Quality Improvement
│   └── [ ] Tests
├── Phase B: Mejoras en Parsers Existentes
│   ├── [ ] PDF: Tabla Detection
│   ├── [ ] DOCX: Tabla Support
│   └── [ ] HTML: Mejoras
└── Phase C: Batch Processing
    ├── [ ] Multiple File Processing
    ├── [ ] Progress Tracking
    └── [ ] Export Options

Versión 1.4 📅 FUTURO
├── Mistral API Integration
├── Advanced Configuration
└── UI Improvements

Versión 2.0 📅 FUTURO
├── Finder Extension
├── Quick Actions
└── Folder Monitoring
```

---

## 🔄 Sistema de Iteraciones Nocturnas

### Estructura de Cada Iteración

```
Iteración N (Ej: NIGHT-001)
├── 📝 Tarea Definida
│   ├── Descripción clara
│   ├── Criterios de aceptación
│   ├── Dependencias
│   └── Tiempo estimado
├── ✅ Implementación
│   ├── Código nuevo/modificado
│   ├── Tests
│   └── Documentación
├── 🧪 Verificación
│   ├── Tests automáticos
│   ├── Verificación manual (si aplica)
│   └── Revisión de código
└── 📤 Commit & Push
    ├── Mensaje descriptivo
    ├── Referencia a la tarea
    └── Tag en el commit
```

### Nomenclatura
- **Commits**: `night/NIGHT-{NNN}-{descripción}`
- **Branches**: `night/{feature}-NIGHT-{NNN}`
- **Issues**: `NIGHT-{NNN}`

---

## 📋 Backlog de Tareas (Priorizadas)

### 🔴 Prioridad Alta (Bloqueantes para la siguiente versión)

#### **NIGHT-001: Implementar Preprocesamiento de Imágenes Básico**
- **Descripción**: Crear implementaciones concretas de `ImageProcessor` usando Core Image para mejorar la calidad de OCR
- **Tareas específicas**:
  1. Implementar `GrayscaleImageProcessor` con CIFilter
  2. Implementar `ContrastEnhancementProcessor` con CIFilter  
  3. Implementar `SharpenImageProcessor` con CIFilter
  4. Implementar `BinarizationProcessor` para imágenes en blanco y negro
  5. Crear `ChainedImageProcessor` para combinar filtros
  6. Añadir presets: `.standard`, `.highQuality`, `.lowLight`, `.printedText`
- **Archivos a modificar/crear**:
  - `Sources/Services/ImageProcessing/ImageProcessor.swift` (nuevo)
  - `Sources/Services/Parsers/ImageParser.swift` (modificar)
- **Tests**:
  - Test de cada procesador individualmente
  - Test de chains de procesadores
  - Test de presets
- **Criterios de aceptación**:
  - ✅ Todos los procesadores compilan
  - ✅ Tests pasan (mínimo 80% cobertura)
  - ✅ No rompe ImageParser existente
  - ✅ Código documentado
- **Dependencias**: Ninguna (solo Core Image, disponible en macOS)
- **Tiempo estimado**: 2 horas
- **Verificación en sandbox**: ✅ Sí (sintaxis Swift)

#### **NIGHT-002: Integrar Preprocesamiento en ImageParser**
- **Descripción**: Conectar los nuevos ImageProcessors con ImageParser y permitir configuración
- **Tareas específicas**:
  1. Modificar `ImageParser` para usar `ImageProcessingPreset` por defecto
  2. Añadir parámetro `imageProcessingPreset` al inicializador
  3. Aplicar preprocesamiento antes de OCR
  4. Añadir opción para desactivar preprocesamiento
- **Archivos a modificar**:
  - `Sources/Services/Parsers/ImageParser.swift`
- **Tests**:
  - Test de ImageParser con diferentes presets
  - Test de ImageParser sin preprocesamiento
- **Criterios de aceptación**:
  - ✅ ImageParser usa preprocesamiento por defecto
  - ✅ Se puede configurar el preset
  - ✅ Tests pasan
  - ✅ README actualizado
- **Dependencias**: NIGHT-001
- **Tiempo estimado**: 1.5 horas
- **Verificación en sandbox**: ✅ Sí

#### **NIGHT-003: Mejorar Detección de Estructura en OCR**
- **Descripción**: Mejorar la detección de tablas, listas y código en OCR
- **Tareas específicas**:
  1. Implementar detección de tablas (líneas horizontales/verticales)
  2. Mejorar detección de listas (viñetas, números, indentación)
  3. Mejorar detección de bloques de código (font monospace, caracteres especiales)
  4. Añadir detección de citas (textos con sangría)
  5. Implementar detección de líneas horizontales
- **Archivos a modificar**:
  - `Sources/Services/Parsers/ImageParser.swift`
- **Tests**:
  - Test de detección de tablas
  - Test de detección de listas
  - Test de detección de código
- **Criterios de aceptación**:
  - ✅ Detección de tablas (mínimo 2x2 celdas)
  - ✅ Detección de listas mejorada
  - ✅ Detección de código mejorada
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 2 horas
- **Verificación en sandbox**: ✅ Sí

### 🟡 Prioridad Media (Mejoras significativas)

#### **NIGHT-004: Soporte para Tablas en PDF**
- **Descripción**: Detectar y extraer tablas desde archivos PDF
- **Tareas específicas**:
  1. Implementar detección de líneas en PDF (horizontales y verticales)
  2. Agrupar celdas de tabla
  3. Extraer texto de cada celda
  4. Convertir a formato Markdown table
- **Archivos a modificar**:
  - `Sources/Services/Parsers/PDFParser.swift`
- **Tests**:
  - Test con PDF que contenga tabla
  - Test de conversión a Markdown table
- **Criterios de aceptación**:
  - ✅ Detección de tablas simples
  - ✅ Conversión a Markdown
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 2.5 horas
- **Verificación en sandbox**: ⚠️ Parcial (sintaxis sí, PDFKit no)

#### **NIGHT-005: Soporte para Tablas en DOCX**
- **Descripción**: Extraer y convertir tablas desde archivos DOCX
- **Tareas específicas**:
  1. Parsing de `<w:tbl>` en XML
  2. Extracción de filas y celdas
  3. Conversión a Markdown table
  4. Manejo de celdas fusionadas (opcional)
- **Archivos a modificar**:
  - `Sources/Services/Parsers/DOCXParser.swift`
- **Tests**:
  - Test con DOCX que contenga tabla
  - Test de conversión a Markdown
- **Criterios de aceptación**:
  - ✅ Detección de tablas
  - ✅ Conversión a Markdown
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 2 horas
- **Verificación en sandbox**: ✅ Sí

#### **NIGHT-006: Procesamiento por Lotes**
- **Descripción**: Permitir procesar múltiples archivos simultáneamente
- **Tareas específicas**:
  1. Añadir botón "Procesar todo" en la UI
  2. Implementar procesamiento concurrent de archivos
  3. Mostrar progreso global
  4. Añadir opción para detener procesamiento
  5. Notificaciones al completar
- **Archivos a modificar**:
  - `Sources/ViewModels/DocumentViewModel.swift`
  - `Sources/Views/ContentView.swift`
- **Tests**:
  - Test de procesamiento concurrent
  - Test de cancelación
- **Criterios de aceptación**:
  - ✅ Procesamiento concurrent funciona
  - ✅ UI muestra progreso
  - ✅ Se puede cancelar
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 2 horas
- **Verificación en sandbox**: ✅ Sí

### 🟢 Prioridad Baja (Mejoras no críticas)

#### **NIGHT-007: Exportación Masiva**
- **Descripción**: Exportar todos los archivos convertidos a una carpeta
- **Tareas específicas**:
  1. Añadir botón "Exportar todo" en la UI
  2. Implementar selección de carpeta de destino
  3. Exportar todos los Markdowns
  4. Manejar conflictos de nombres
  5. Mostrar resumen de exportación
- **Archivos a modificar**:
  - `Sources/ViewModels/DocumentViewModel.swift`
  - `Sources/Views/ContentView.swift`
  - `Sources/Services/Export/MarkdownExporter.swift`
- **Tests**:
  - Test de exportación masiva
  - Test de manejo de conflictos
- **Criterios de aceptación**:
  - ✅ Exportación masiva funciona
  - ✅ Manejo de conflictos
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 1.5 horas

#### **NIGHT-008: Configuración de OCR**
- **Descripción**: Permitir configurar opciones de OCR
- **Tareas específicas**:
  1. Crear vista de configuración
  2. Añadir selección de idiomas OCR
  3. Añadir selección de preset de preprocesamiento
  4. Añadir opción de nivel de precisión
  5. Guardar preferencias
- **Archivos a crear/modificar**:
  - `Sources/Views/SettingsView.swift` (nuevo)
  - `Sources/ViewModels/SettingsViewModel.swift` (nuevo)
  - `Sources/App/MarkdownDropApp.swift` (modificar)
- **Tests**:
  - Test de guardado de preferencias
  - Test de aplicación de configuración
- **Criterios de aceptación**:
  - ✅ Configuración accesible
  - ✅ Preferencias se guardan
  - ✅ Preferencias se aplican
  - ✅ Tests pasan
- **Dependencias**: NIGHT-001, NIGHT-002
- **Tiempo estimado**: 2 horas

#### **NIGHT-009: Mejoras en HTML Parser**
- **Descripción**: Mejorar la conversión HTML a Markdown
- **Tareas específicas**:
  1. Mejorar manejo de tablas HTML
  2. Añadir soporte para definiciones (`<dl>`, `<dt>`, `<dd>`)
  3. Mejorar manejo de enlaces con texto complejo
  4. Añadir soporte para subrayado
  5. Mejorar manejo de estilos inline
- **Archivos a modificar**:
  - `Sources/Services/Parsers/HTMLParser.swift`
- **Tests**:
  - Test de tablas HTML
  - Test de definiciones
  - Test de estilos inline
- **Criterios de aceptación**:
  - ✅ Tablas HTML convertidas
  - ✅ Definiciones convertidas
  - ✅ Tests pasan
- **Dependencias**: Ninguna
- **Tiempo estimado**: 2 horas

---

## 📝 Plantilla para Nuevas Tareas

```markdown
#### **NIGHT-{NNN}: {Título de la Tarea}**
- **Descripción**: {Descripción clara y específica}
- **Tareas específicas**:
  1. {Paso 1}
  2. {Paso 2}
  3. {Paso 3}
- **Archivos a modificar/crear**:
  - `{archivo1}`
  - `{archivo2}`
- **Tests**:
  - Test de {funcionalidad 1}
  - Test de {funcionalidad 2}
- **Criterios de aceptación**:
  - ✅ {Criterio 1}
  - ✅ {Criterio 2}
  - ✅ {Criterio 3}
- **Dependencias**: {Ninguna o lista de tareas previas}
- **Tiempo estimado**: {X} horas
- **Verificación en sandbox**: {✅ Sí / ⚠️ Parcial / ❌ No}
```

---

## 🎯 Orden de Ejecución Recomendado

```
Fase 1: Preprocesamiento de Imágenes (2 iteraciones)
├── NIGHT-001: ImageProcessor Implementations
└── NIGHT-002: Integrar en ImageParser

Fase 2: Mejoras en Parsers (3 iteraciones)
├── NIGHT-003: Mejorar OCR Structure Detection
├── NIGHT-004: PDF Table Support
└── NIGHT-005: DOCX Table Support

Fase 3: Funcionalidades de Batch (2 iteraciones)
├── NIGHT-006: Batch Processing
└── NIGHT-007: Batch Export

Fase 4: Configuración y UI (2 iteraciones)
├── NIGHT-008: OCR Configuration
└── NIGHT-009: HTML Parser Improvements
```

---

## 🛠️ Herramientas y Comandos para Verificación

### Verificación de Sintaxis (en sandbox)
```bash
# Verificar que el código Swift es válido
# (Nota: No podemos compilar, pero podemos verificar sintaxis)

# Contar líneas de código
find Sources -name "*.swift" -exec wc -l {} + | tail -1

# Verificar estructura del proyecto
find . -name "*.swift" | sort

# Verificar que no hay errores de indentación
grep -r "^[[:space:]]*[[:space:]]" Sources/ || echo "No hay tabs/espacios mixtos"
```

### Verificación de Tests (en Mac real)
```bash
cd Apps/MarkdownDrop
swift test --filter {NombreDelTest}
swift test
```

### Verificación de Build (en Mac real)
```bash
swift build
swift run
```

---

## 📊 Métricas de Progreso

### Por Iteración
- [ ] Tarea completada
- [ ] Código implementado
- [ ] Tests creados
- [ ] Documentación actualizada
- [ ] Commit con mensaje descriptivo
- [ ] Push a repositorio

### Por Versión
- [ ] Todas las tareas de la versión completadas
- [ ] Todos los tests pasan
- [ ] README actualizado
- [ ] Tag de versión creado

---

## 🚨 Reglas de Seguridad para Modo Nocturno

### ❌ NUNCA HACER
- [ ] Modificar código sin tests
- [ ] Romper funcionalidades existentes
- [ ] Introducir secretos o datos privados
- [ ] Hacer commits gigantes (más de 500 líneas cambiadas)
- [ ] Eliminar código sin justificación
- [ ] Modificar el historial Git (rebase, amend, etc.)

### ✅ SIEMPRE HACER
- [ ] Crear tests para nuevo código
- [ ] Verificar que tests existentes pasan
- [ ] Documentar código complejo
- [ ] Hacer commits pequeños y atómicos
- [ ] Usar mensajes de commit descriptivos
- [ ] Actualizar README cuando sea relevante

---

## 📞 Comunicación y Tracking

### Mensajes de Commit
```
night/NIGHT-{NNN}-{descripción-corta}

{Descripción detallada}

- {Cambio 1}
- {Cambio 2}
- {Cambio 3}

Tests: {tests añadidos/modificados}
Verificación: {qué se verificó}
```

### Tracking de Progreso
Cada commit debe:
1. Referenciar la tarea (ej: `NIGHT-001`)
2. Incluir qué se implementó
3. Incluir qué tests se añadieron
4. Incluir qué verificaciones se hicieron

---

## 🎉 Criterios para Finalizar el Modo Nocturno

El modo nocturno se considera completado cuando:

1. ✅ **Todas las tareas priorizadas están completadas**
2. ✅ **Todos los tests pasan** (en Mac real)
3. ✅ **El código compila sin errores**
4. ✅ **La documentación está actualizada**
5. ✅ **Todos los commits están pushed al repositorio**
6. ✅ **No hay errores críticos pendientes**

---

## 📅 Próximos Pasos

1. **Empezar con NIGHT-001**: Implementar ImageProcessor
2. **Verificar en sandbox**: Sintaxis Swift válida
3. **Hacer commit**: `night/NIGHT-001-Implement ImageProcessor`
4. **Continuar con NIGHT-002**: Integrar en ImageParser
5. **Repetir el ciclo** hasta completar la fase

---

**Nota**: Este plan permite trabajar de forma **completamente autónoma**. Cada tarea está definida con suficiente detalle para que el agente pueda implementarla sin necesidad de aclaraciones adicionales. Las dependencias están claramente marcadas, y los criterios de aceptación son objetivos y verificables.

**¿Listo para empezar con NIGHT-001?** 🚀
