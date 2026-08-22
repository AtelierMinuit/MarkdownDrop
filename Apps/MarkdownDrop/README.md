# Markdown Drop

## Descripción

**Markdown Drop** es una utilidad nativa para macOS que permite convertir documentos a Markdown de forma sencilla. Arrastra y suelta archivos en la ventana de la aplicación para convertirlos automáticamente a formato Markdown.

## Estado actual

✅ **MVP Inicial Completado**

Esta versión implementa las funcionalidades básicas del MVP:
- Arrastre y suelta de archivos desde Finder
- Reconocimiento de archivos compatibles
- Conversión de `.txt` y `.html` a Markdown
- Visualización del resultado
- Copiar Markdown al portapapeles
- Guardado seguro como archivo `.md`
- Preservación del archivo original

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
- **`MarkdownExporter`**: Maneja la exportación a archivos Markdown
- **`DocumentViewModel`**: Gestiona el estado y la lógica de la aplicación
- **`ContentView`**: Interfaz principal de SwiftUI

## Formatos soportados

### Soportado actualmente:

- ✅ **TXT** - Archivos de texto plano
- ✅ **HTML** - Archivos HTML (con soporte para encabezados, párrafos, listas, enlaces, etc.)

### Próximamente:

- 🔜 PDF
- 🔜 DOCX
- 🔜 OCR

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

## Uso

### Arrastre y suelta

1. Abre la aplicación Markdown Drop
2. Arrastra uno o varios archivos desde Finder a la ventana
3. Los archivos compatibles se procesarán automáticamente
4. Selecciona un archivo para ver el resultado en Markdown

### Menú de acciones

- **Copiar**: Copia el Markdown del archivo seleccionado al portapapeles
- **Copiar todo**: Copia el Markdown de todos los archivos convertidos
- **Guardar como...**: Guarda el Markdown seleccionado como archivo `.md`

### Estados de los archivos

- **Pendiente**: El archivo está en cola para ser procesado
- **Procesando**: El archivo se está convirtiendo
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

## Limitaciones actuales

1. **Formatos limitados**: Actualmente solo soporta TXT y HTML
2. **Conversión básica**: La conversión HTML a Markdown es básica y puede no manejar casos complejos
3. **Sin configuración**: No hay opciones de configuración disponibles
4. **Sin procesamiento por lotes**: Los archivos se procesan individualmente
5. **Interfaz sencilla**: La interfaz es funcional pero básica

## Siguientes etapas

### Versión 1.1
- [ ] Soporte para PDF
- [ ] Soporte para DOCX
- [ ] Mejoras en la conversión HTML
- [ ] Configuración de opciones de conversión

### Versión 1.2
- [ ] Soporte para OCR (reconocimiento de texto en imágenes)
- [ ] Integración con Mistral API para mejora de texto
- [ ] Procesamiento por lotes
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
