# Markdown Drop

## Descripción

**Markdown Drop** es una utilidad nativa para macOS que permite convertir documentos a Markdown de forma sencilla. Arrastra y suelta archivos en la ventana de la aplicación para convertirlos automáticamente a formato Markdown.

## Estado actual

✅ **Versión 1.2 - Soporte para OCR**

Esta versión implementa:
- Arrastre y suelta de archivos desde Finder
- Reconocimiento de archivos compatibles
- Conversión de `.txt`, `.html`, `.pdf`, `.docx` y **imágenes** a Markdown
- Visualización del resultado
- Copiar Markdown al portapapeles
- Guardado seguro como archivo `.md`
- Preservación del archivo original
- Procesamiento asíncrono con Swift Concurrency
- **OCR (Reconocimiento Óptico de Carácteres) usando Vision framework**

## Requisitos

- **macOS 13.0 (Ventura)** o superior
- **Xcode 15.0** o superior para compilar
- **Apple Silicon (arm64)** recomendado

## Arquitectura

La aplicación sigue una arquitectura sencilla y modular:

```
MarkdownDrop/
├── Sources/
│   ├── App/               # Punto de entrada de la aplicación
│   ├── Models/           # Modelos de datos (ParsedDocument, FileItem, etc.)
│   ├── ViewModels/       # Lógica de negocio y estado
│   ├── Views/            # Interfaz de usuario (SwiftUI)
│   └── Services/         # Servicios (Parsers, Exportación)
│       ├── Parsers/      # Implementaciones de parsers
│       │   ├── TXTParser.swift
│       │   ├── HTMLParser.swift
│       │   ├── PDFParser.swift
│       │   ├── DOCXParser.swift
│       │   └── ImageParser.swift  # OCR
│       └── Export/       # Exportación a archivos
├── Tests/               # Pruebas unitarias
│   ├── TestFixtures/    # Archivos de prueba
│   └── MarkdownDropTests/ # Tests
└── Package.swift        # Configuración del paquete Swift
```

### Componentes principales

- **`DocumentParser`**: Protocolo para implementar parsers de diferentes formatos
- **`TXTParser`**: Parser para archivos de texto plano
- **`HTMLParser`**: Parser para archivos HTML
- **`PDFParser`**: Parser para archivos PDF usando PDFKit
- **`DOCXParser`**: Parser para archivos DOCX (Office Open XML)
- **`ImageParser`**: Parser para imágenes con OCR usando Vision framework
- **`MarkdownExporter`**: Maneja la exportación a archivos Markdown
- **`DocumentViewModel`**: Gestiona el estado y la lógica de la aplicación
- **`ContentView`**: Interfaz principal de SwiftUI

## Formatos soportados

### Soportado actualmente:

- ✅ **TXT** - Archivos de texto plano
- ✅ **HTML** - Archivos HTML (con soporte para encabezados, párrafos, listas, enlaces, etc.)
- ✅ **PDF** - Archivos PDF (extracción de texto usando PDFKit)
- ✅ **DOCX** - Archivos Word (Office Open XML)
- ✅ **Imágenes** - PNG, JPG, JPEG, HEIC, HEIF, TIFF, BMP, GIF (con OCR usando Vision)

### Próximamente:

- 🔜 Mejoras en la conversión PDF (detección de estructura avanzada)
- 🔜 Soporte para tablas en DOCX
- 🔜 Procesamiento por lotes
- 🔜 Configuración de opciones de conversión
- 🔜 Integración con Mistral API para mejora de texto

## Cómo ejecutar/compilar

### Usando Xcode

1. Abre el proyecto en Xcode:
   ```bash
   xed Apps/MarkdownDrop
   ```

2. Selecciona el esquema `MarkdownDrop`

3. Compila y ejecuta (⌘ + R)

### Usando Swift Package Manager

1. Navega al directorio de la aplicación:
   ```bash
   cd Apps/MarkdownDrop
   ```

2. Compila en modo debug:
   ```bash
   swift build
   ```

3. Ejecuta la aplicación:
   ```bash
   swift run
   ```

4. Para compilar en modo release:
   ```bash
   swift build -c release
   ```

## Diseño y UX (v1.4+)

La interfaz se rediseña siguiendo las HIG de macOS con SwiftUI nativo:

- **`NavigationSplitView`** nativo (sidebar + detalle) en lugar de un split artesanal.
- **Toolbar único** con acciones centralizadas y atajos de teclado: ⌘O abrir, ⌘S guardar, ⌘C copiar, ⌘⇧R procesar todo, ⌘⇧C copiar todo, ⌘⌫ limpiar.
- **Menú de app** con `Commands` para Abrir, Procesar todo, Copiar todo y Limpiar lista.
- **Preferencias (⌘,)** con pestañas General / OCR / Exportación, persistentes vía `@AppStorage`.
- **Vista previa** con conmutador Fuente ↔ Render (resaltado ligero con `AttributedString` nativo, sin dependencias).
- **Estados vacíos, de error e incompatibles** accionables (Reintentar / Quitar) y un **banner de error** visible (antes silencioso).
- **Feedback visual de drag-over** al arrastrar archivos.
- **Menús contextuales funcionales** en cada archivo (Copiar ruta / Reintentar / Eliminar).
- **Sistema de diseño** centralizado en `Sources/DesignSystem/AppDesign.swift` (tokens de color, espaciado y componentes reutilizables).
- **Accesibilidad**: `accessibilityLabel`/`accessibilityValue` en filas, iconos y botones.
- **Tema claro/oscuro** con `preferredColorScheme` y colores semánticos adaptativos.
- **i18n** preparado con `Localizable.strings` (ES base; las cadenas usan `NSLocalizedString`).

La auditoría detallada de UX está en [`DESIGN_AUDIT.md`](DESIGN_AUDIT.md).

## Uso

### Arrastre y suelta

1. Abre la aplicación Markdown Drop
2. Arrastra uno o varios archivos desde Finder a la ventana
3. Los archivos compatibles se procesarán automáticamente
4. Selecciona un archivo para ver el resultado en Markdown

### OCR (Reconocimiento de Texto en Imágenes)

Markdown Drop puede extraer texto de imágenes usando el **Vision framework** de Apple:

- Arrastra imágenes (PNG, JPG, HEIC, etc.) a la ventana
- El texto se reconocerá automáticamente
- El resultado se convertirá a Markdown
- Funciona completamente **offline** en tu dispositivo

**Idiomas soportados para OCR:**
- Inglés (en)
- Español (es)
- Francés (fr)
- Alemán (de)
- Italiano (it)
- Portugués (pt)

### Menú de acciones

- **Copiar**: Copia el Markdown del archivo seleccionado al portapapeles
- **Copiar todo**: Copia el Markdown de todos los archivos convertidos
- **Guardar como...**: Guarda el Markdown seleccionado como archivo `.md`

### Estados de los archivos

- **Pendiente**: El archivo está en cola para ser procesado
- **Procesando**: El archivo se está convirtiendo (OCR puede tardar unos segundos)
- **Convertido**: El archivo ha sido convertido exitosamente
- **No compatible**: El formato del archivo no está soportado
- **Error**: Ocurrió un error al procesar el archivo

## Privacidad

Markdown Drop respeta tu privacidad:

- ❌ **No recopila datos personales**
- ❌ **No envía información a servidores externos**
- ❌ **No incluye telemetría ni seguimiento**
- ❌ **No requiere permisos de red**
- ✅ **Todos los archivos se procesan localmente**
- ✅ **Los archivos originales nunca se modifican**
- ✅ **El contenido convertido solo se guarda donde tú lo indiques**
- ✅ **OCR se ejecuta completamente en tu dispositivo**

## Limitaciones actuales

1. **PDF**: La extracción de estructura (encabezados, listas) es limitada
2. **DOCX**: No soporta tablas ni imágenes
3. **OCR**: Requiere macOS 10.15+ para Vision framework
4. **OCR**: La precisión depende de la calidad de la imagen
5. **OCR**: Idiomas limitados (se pueden añadir más)
6. **Sin configuración**: No hay opciones de configuración disponibles
7. **Interfaz sencilla**: La interfaz es funcional pero básica

## Siguientes etapas

### Versión 1.3
- [ ] Mejoras en la conversión PDF (detección de estructura avanzada)
- [ ] Soporte para tablas en DOCX
- [ ] Procesamiento por lotes
- [ ] Configuración de opciones de conversión

### Versión 1.4
- [ ] Integración con Mistral API para mejora de texto
- [ ] OCR avanzado con preprocesamiento de imágenes
- [ ] Soporte para más idiomas en OCR
- [ ] Exportación masiva

### Versión 2.0
- [ ] Extensión de Finder
- [ ] Quick Actions
- [ ] Monitorización de carpetas
- [ ] Sincronización con iCloud

## Contribución

Las contribuciones son bienvenidas. Por favor, sigue las pautas de contribución del repositorio principal.

## Licencia

Este proyecto forma parte del repositorio [aplicaciones-macos-automatizacion](https://github.com/giorgiogpt/aplicaciones-macos-automatizacion) y sigue la misma licencia.

---

Desarrollado con Swift, SwiftUI y APIs nativas de Apple para macOS.

**Technologías usadas:**
- Swift 5.9+
- SwiftUI
- PDFKit
- Vision framework (OCR)
- UniformTypeIdentifiers
- Swift Concurrency (async/await)
