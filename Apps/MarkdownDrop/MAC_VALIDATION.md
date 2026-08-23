# 🍎 MAC_VALIDATION.md - Validaci\u00f3n Local en macOS

**Proyecto**: Markdown Drop v1.3  
**Objetivo**: Validar el proyecto en un Mac real antes de declarar v1.3 como estable  
**Requerido**: macOS 13+ (Ventura o superior)  
**Arquitectura**: Apple Silicon (arm64) o Intel (x86_64)  

---

## \u26a0\ufe0f ADVERTENCIA IMPORTANTE

**NO DECLARES v1.3 COMO ESTABLE HASTA QUE TODOS LOS PASOS DE ESTE DOCUMENTO SE EJECUTEN CON \u00c9XITO**

Este documento contiene una **secuencia exacta y reproducible** para validar Markdown Drop en un Mac real.

---

## \u2139\ufe0f PRE-REQUISITOS

### 1. Requisitos del Sistema

| Requisito | M\u00ednimo | Recomendado | C\u00f3mo verificar |
|-----------|-----------|-------------|-------------------|
| **macOS** | 13.0 (Ventura) | 14.0+ (Sonoma) | `sw_vers` |
| **Arquitectura** | Apple Silicon o Intel | Apple Silicon | `uname -m` |
| **Xcode** | 14.0 | 15.0+ | `xcode-select --version` |
| **Swift** | 5.9 | 5.10+ | `swift --version` |
| **Disk Space** | 500 MB | 1 GB+ | `df -h` |
| **Memory** | 4 GB | 8 GB+ | `sysctl hw.memsize` |

### 2. Verificar Entorno

Ejecuta estos comandos **ANTES** de empezar:

```bash
# 1. Verificar macOS version
sw_vers
# Expected: ProductVersion:    13.x o superior

# 2. Verificar arquitectura
uname -m
# Expected: arm64 (Apple Silicon) o x86_64 (Intel)

# 3. Verificar Xcode
xcode-select --version
# Expected: xcode-select version 23xx o superior

# 4. Verificar Swift
swift --version
# Expected: Apple Swift version 5.9 o superior

# 5. Verificar unzip (requerido para DOCX)
which unzip
# Expected: /usr/bin/unzip

# 6. Verificar git
git --version
# Expected: git version 2.x.x
```

**Si alg\u00fan requisito no se cumple, DET\u00c9N la validaci\u00f3n y actualiza el sistema.**

---

## \u2193\ufe0f PREPARACI\u00d3N

### Paso 0: Clonar el Repositorio

```bash
# Navegar a directorio de trabajo
cd ~/Projects

# Clonar el repositorio (si no est\u00e1 ya clonado)
git clone https://github.com/giorgiogpt/aplicaciones-macos-automatizacion.git
cd aplicaciones-macos-automatizacion/Apps/MarkdownDrop

# Verificar branch
git status
# Expected: On branch develop/v1.4 o main

# Asegurar que est\u00e1s en el commit correcto
git log --oneline -1
# Expected: Deber\u00edas ver el \u00faltimo commit de v1.3
```

### Paso 1: Verificar Estado del Repositorio

```bash
# Verificar que no hay cambios sin commit
git status
# Expected: "nothing to commit, working tree clean"

# Si hay cambios, hacer reset
git reset --hard HEAD

# Verificar que no hay archivos sin trackear
git status --porcelain
# Expected: Vac\u00edo (ninguna salida)
```

---

## \u2699\ufe0f BUILD

### Paso 2: Compilar el Proyecto

```bash
# Navegar al directorio del proyecto
cd ~/Projects/aplicaciones-macos-automatizacion/Apps/MarkdownDrop

# Limpiar build anterior (si existe)
rm -rf .build

# Compilar en modo Release
swift build --configuration release 2>&1 | tee build_log_$(date +%Y%m%d_%H%M%S).txt

# Verificar resultado
echo "Build exit code: $?"
```

#### \u2705 Resultado Esperado

```
Build exit code: 0
[0/1] Compiling MarkdownDropApp.swift...
[1/1] Compiling ContentView.swift...
...
[34/34] Linking MarkdownDrop...
Build complete! (X.XXs)
```

#### \u274c Posibles Errores

| Error | Causa | Soluci\u00f3n |
|-------|-------|---------|
| `StrictConcurrency` | Swift 5.9 no soporta | Remover de Package.swift |
| `module not found` | Framework faltante | Verificar SDK de macOS |
| `cannot find type` | Import faltante | Verificar imports |
| `linker command failed` | Arquitectura | Usar `arch -arm64` |

#### \u2192 Acciones si Falla

1. **Si falla por StrictConcurrency:**
   ```bash
   # Editar Package.swift
   sed -i '/StrictConcurrency/d' Package.swift
   git diff Package.swift  # Verificar cambios
   ```

2. **Reintentar build:**
   ```bash
   swift build --configuration release
   ```

---

## \u2728\ufe0f TESTS

### Paso 3: Ejecutar Tests

```bash
# Ejecutar todos los tests
swift test --configuration debug 2>&1 | tee test_log_$(date +%Y%m%d_%H%M%S).txt

# Verificar resultado
echo "Test exit code: $?"
```

#### \u2705 Resultado Esperado (Parcial)

```
Test Suite 'MarkdownDropTests' started at YYYY-MM-DD HH:MM:SS.SSS
Test Suite 'ParsedDocumentTests' started
   Test Case 'testEmptyDocument' passed (0.001 seconds)
   Test Case 'testDocumentWithText' passed (0.001 seconds)
   ...
Test Suite 'ParsedDocumentTests' passed (0.005 seconds)
Test Suite 'MarkdownExporterTests' started
   ...
Test Suite 'MarkdownExporterTests' passed (0.010 seconds)
...

Test Suite 'MarkdownDropTests' passed (X.XXX seconds)
     Executed 63 tests, with 0 failures (0 unexpected) in X.XXX (X.XXX) seconds
```

#### \u26a0\ufe0f NOTA IMPORTANTE SOBRE TESTS

**Solo 63 tests se ejecutar\u00e1n en el sandbox.** Los dem\u00e1s requieren:
- PDFKit (PDFParserTests)
- Vision/CoreImage (ImageParserTests, ImageProcessorTests)
- AppKit (DocumentViewModelTests, UI tests)

**En un Mac real, DEBER\u00cdAN ejecutarse todos los tests.**

#### \u274c Posibles Errores

| Error | Causa | Soluci\u00f3n |
|-------|-------|---------|
| `library not found` | Framework faltante | Instalar SDK |
| `symbol not found` | S\u00edmbolo de framework | Verificar deployment target |
| `Test failed` | Test fallando | Investigar y corregir |

---

## \u25b6\ufe0f EJECUCI\u00d3N

### Paso 4: Ejecutar la Aplicaci\u00f3n

```bash
# Ejecutar la aplicaci\u00f3n
swift run 2>&1 | tee run_log_$(date +%Y%m%d_%H%M%S).txt

# O encontrar el ejecutable
.find .build -name "MarkdownDrop" -type f

# Ejecutar directamente
.build/debug/MarkdownDrop 2>&1 | tee run_direct_log.txt
```

#### \u2705 Resultado Esperado

La aplicaci\u00f3n deber\u00eda abrirse y mostrar:
- Ventana principal con t\u00edtulo "Markdown Drop"
- \u00c1rea de drop con mensaje "Arrastra documentos aqu\u00ed"
- Barra de men\u00fa con opciones

#### \u274c Posibles Errores

| Error | Causa | Soluci\u00f3n |
|-------|-------|---------|
| `Failed to open app` | Permisos | `chmod +x .build/debug/MarkdownDrop` |
| `Library not loaded` | Framework | Verificar @rpath |
| `Entitlements missing` | App Sandbox | Configurar entitlements |

---

## \u1f4c1 PRUEBAS FUNCIONALES

### \u2630 Requisitos Previos

Crea un directorio de prueba con archivos:

```bash
# Crear directorio de prueba
mkdir -p ~/Desktop/MarkdownDrop_Test
cd ~/Desktop/MarkdownDrop_Test

# Crear archivo TXT
echo "Hola Mundo\nEste es un archivo de prueba.\n\nSegunda l\u00ednea." > test.txt

# Crear archivo HTML
cat > test.html << 'EOF'
<!DOCTYPE html>
<html>
<head><title>Test</title></head>
<body>
<h1>T\u00edtulo</h1>
<p>P\u00e1rrafo con <strong>negritas</strong> y <em>cursivas</em>.</p>
<ul>
<li>Item 1</li>
<li>Item 2</li>
</ul>
</body>
</html>
EOF

# Crear PDF de texto (usar TextEdit o similar)
# Crear DOCX (usar Word o similar)
# Descargar imagen de prueba (PNG o JPG con texto)
```

### Paso 5: Prueba TXT

**Acci\u00f3n**: Arrastra `test.txt` a la aplicaci\u00f3n

#### \u2705 Resultado Esperado
- Archivo aparece en la lista
- Estado cambia de "Pendiente" a "Procesando" a "Convertido"
- Previsualizaci\u00f3n muestra el contenido del archivo
- Markdown generado es id\u00e9ntico al texto original

#### \u2717 Verificar
```bash
# El Markdown deber\u00eda ser:
# Hola Mundo
# Este es un archivo de prueba.
# 
# Segunda l\u00ednea.
```

---

### Paso 6: Prueba HTML

**Acci\u00f3n**: Arrastra `test.html` a la aplicaci\u00f3n

#### \u2705 Resultado Esperado
- Archivo procesado correctamente
- Markdown generado:
  ```markdown
  # T\u00edtulo
  
  P\u00e1rrafo con **negritas** y *cursivas*.
  
  - Item 1
  - Item 2
  ```

#### \u2717 Verificar
- Headings convertidos correctamente
- Formato (negritas, cursivas) preservado
- Listas convertidas a Markdown

---

### Paso 7: Prueba PDF (Texto)

**Requisito**: PDF con texto seleccionable (no escaneado)

**Acci\u00f3n**: Arrastra un PDF de texto a la aplicaci\u00f3n

#### \u2705 Resultado Esperado
- Texto extra\u00eddo correctamente
- Estructura preservada (p\u00e1rrafos, saltos de l\u00ednea)

#### \u26a0\ufe0f NOTA
- **PDFs escaneados (solo im\u00e1genes) NO funcionar\u00e1n**
- Esto es una limitaci\u00f3n conocida de PDFKit
- Para PDFs escaneados, usar OCR (arrastrar como imagen)

---

### Paso 8: Prueba PDF (Escaneado)

**Acci\u00f3n**: Arrastra un PDF escaneado (solo im\u00e1gen) a la aplicaci\u00f3n

#### \u2705 Resultado Esperado
- **NO** se extrae texto autom\u00e1ticamente
- El archivo aparece como "No compatible" o error

#### \u2139\ufe0f Soluci\u00f3n Alternativa
- Convertir PDF a imagen (PNG/JPG) primero
- Luego arrastrar la imagen para OCR

---

### Paso 9: Prueba DOCX

**Requisito**: Archivo DOCX v\u00e1lido

**Acci\u00f3n**: Arrastra un archivo .docx a la aplicaci\u00f3n

#### \u2705 Resultado Esperado (Despu\u00e9s de correcci\u00f3n)
- Texto extra\u00eddo correctamente
- Formato b\u00e1sico preservado
- Tablas convertidas a Markdown (si aplicable)

#### \u26a0\ufe0f NOTA IMPORTANTE
**DOCXParser NO FUNCIONA en v1.3 sin la correcci\u00f3n de ZIP.**

Si DOCX no funciona, aplicar el parche:

```bash
# En DOCXParser.swift, reemplazar extractDocumentXML con:
# (Ver AUDITORIA_v1.3.md para la implementaci\u00f3n correcta)
```

---

### Paso 10: Prueba Imagen (PNG/JPG) con Texto

**Requisito**: Imagen con texto claro (foto de documento, screenshot)

**Acci\u00f3n**: Arrastra una imagen PNG o JPG con texto a la aplicaci\u00f3n

#### \u2705 Resultado Esperado
- Imagen procesada con OCR
- Texto extra\u00eddo correctamente
- Estado cambia a "Convertido"

#### \u2717 Verificar
- Texto legible
- Estructura detectada (p\u00e1rrafos, l\u00edneas)
- Sin errores de OCR

#### \u26a0\ufe0f NOTA
- Calidad depende de la imagen
- Mejor con texto impreso claro
- Puede fallar con escritura a mano

---

### Paso 11: Prueba Procesamiento por Lotes

**Acci\u00f3n**: Arrastra m\u00e1s de un archivo a la vez

#### \u2705 Resultado Esperado
- Todos los archivos aparecen en la lista
- Procesamiento secuencial con barra de progreso
- Cada archivo pasa por estados: Pendiente \u2192 Procesando \u2192 Convertido

#### \u2717 Verificar
- Barra de progreso funciona
- Contador de archivos procesados
- Cancelaci\u00f3n funciona (bot\u00f3n Cancelar)

---

### Paso 12: Prueba Exportaci\u00f3n

**Acci\u00f3n**: 
1. Procesar un archivo
2. Hacer clic en "Guardar como..."
3. Seleccionar ubicaci\u00f3n y guardar

#### \u2705 Resultado Esperado
- Archivo Markdown guardado correctamente
- Contenido id\u00e9ntico al previsualizado
- Extensi\u00f3n .md

#### \u2717 Verificar
```bash
# Verificar archivo guardado
cat ~/Desktop/test.md
# Deber\u00eda mostrar el Markdown generado
```

---

### Paso 13: Prueba Copiar al Portapapeles

**Acci\u00f3n**: 
1. Procesar un archivo
2. Hacer clic en "Copiar Markdown"
3. Pegar en TextEdit o similar

#### \u2705 Resultado Esperado
- Contenido copiado al portapapeles
- Pegado muestra Markdown correcto

---

## \u1f4dd VERIFICACI\u00d3N DE INTEGRIDAD

### Paso 14: Verificar Archivos Originales Intactos

```bash
# Comparar hashes antes y despu\u00e9s
cd ~/Desktop/MarkdownDrop_Test

# Antes de procesar (guardar hash)
md5 test.txt > before.md5
md5 test.html >> before.md5

# Despu\u00e9s de procesar todos los archivos
md5 test.txt > after.md5
md5 test.html >> after.md5

# Comparar
diff before.md5 after.md5
```

#### \u2705 Resultado Esperado
```
# No hay diferencias
```

**Los archivos originales NO deben ser modificados.**

---

## \u1f4ca REGISTRO DE RESULTADOS

### Tabla de Validaci\u00f3n

| Prueba | Descripci\u00f3n | Resultado | Notas | Fecha |
|--------|-------------|-----------|-------|-------|
| Build | Compilaci\u00f3n exitosa | ⬜ Pendiente | | |
| Tests (63) | Tests independientes | ⬜ Pendiente | | |
| Tests (110) | Tests macOS | ⬜ Pendiente | | |
| TXT | Archivo de texto | ⬜ Pendiente | | |
| HTML | Archivo HTML | ⬜ Pendiente | | |
| PDF Texto | PDF con texto | ⬜ Pendiente | | |
| PDF Escaneado | PDF imagen | ⬜ Pendiente | | |
| DOCX | Word documento | ⬜ Pendiente | | |
| PNG/JPG | Imagen con texto | ⬜ Pendiente | | |
| Batch | M\u00e1ltiples archivos | ⬜ Pendiente | | |
| Export | Guardar Markdown | ⬜ Pendiente | | |
| Copy | Copiar a portapapeles | ⬜ Pendiente | | |
| Integridad | Archivos intactos | ⬜ Pendiente | | |

### Instrucciones de Registro

1. **Antes de cada prueba**: Anota la hora de inicio
2. **Durante la prueba**: Toma screenshots si es necesario
3. **Despu\u00e9s de cada prueba**:
   - Marca ✅ si pasa
   - Marca ❌ si falla
   - Anota el error específico
   - Guarda logs relevantes

---

## \u1f4cc LOGS Y EVIDENCIA

### Archivos de Log Generados

```bash
# Listar todos los logs generados
ls -la ~/Projects/aplicaciones-macos-automatizacion/Apps/MarkdownDrop/*.log
ls -la ~/Projects/aplicaciones-macos-automatizacion/Apps/MarkdownDrop/*.txt
```

### Qu\u00e9 Guardar

1. **build_log_*.txt** - Log de compilaci\u00f3n
2. **test_log_*.txt** - Log de tests
3. **run_log_*.txt** - Log de ejecuci\u00f3n
4. **Screenshots** - De la aplicaci\u00f3n en acci\u00f3n
5. **Archivos de prueba** - Los archivos usados para testing
6. **Resultados exportados** - Los archivos Markdown generados

### Directorios de Evidencia

```bash
# Crear estructura de evidencia
mkdir -p ~/Desktop/MarkdownDrop_Validation/
  Logs/
  Screenshots/
  TestFiles/
  Results/

# Copiar logs
cp *.log ~/Desktop/MarkdownDrop_Validation/Logs/
cp *.txt ~/Desktop/MarkdownDrop_Validation/Logs/

# Copiar archivos de prueba
cp ~/Desktop/MarkdownDrop_Test/* ~/Desktop/MarkdownDrop_Validation/TestFiles/
```

---

## \u2705 CRITERIOS DE \u00c9XITO

### Para Declarar v1.3 como ESTABLE

- [ ] ✅ Build exitoso (exit code 0)
- [ ] ✅ Todos los tests pasan (0 failures)
- [ ] ✅ Aplicaci\u00f3n se ejecuta sin crashear
- [ ] ✅ TXT procesado correctamente
- [ ] ✅ HTML procesado correctamente
- [ ] ✅ PDF (texto) procesado correctamente
- [ ] ✅ DOCX procesado correctamente (despu\u00e9s de correcci\u00f3n)
- [ ] ✅ Imagen (PNG/JPG) procesada correctamente
- [ ] ✅ Procesamiento por lotes funciona
- [ ] ✅ Exportaci\u00f3n funciona
- [ ] ✅ Copiar al portapapeles funciona
- [ ] ✅ Archivos originales intactos

### Para Declarar v1.3 como PRODUCCI\u00d3N READY

Todos los criterios de \u00c9xito +:
- [ ] Validaci\u00f3n ejecutada en macOS 13+
- [ ] Validaci\u00f3n ejecutada en macOS 14+ (Sonoma)
- [ ] Validaci\u00f3n ejecutada en Apple Silicon
- [ ] Validaci\u00f3n ejecutada en Intel Mac
- [ ] Todos los defectos cr\u00edticos corregidos (AUDIT-001, AUDIT-002)
- [ ] Documentaci\u00f3n actualizada con resultados reales

---

## \u2192 PR\u00d3XIMOS PASOS

### Si Todo Pasa

1. **Corregir defectos cr\u00edticos:**
   ```bash
   # Aplicar parches de AUDITORIA_v1.3.md
   ```

2. **Actualizar documentaci\u00f3n:**
   - Actualizar README.md con resultados reales
   - Remover afirmaciones sin evidencia
   - A\u00f1adir secci\u00f3n de validaci\u00f3n

3. **Crear tag de release:**
   ```bash
   git tag v1.3
   git push origin v1.3
   ```

4. **Declarar v1.3 como estable**

### Si Algo Falla

1. **Documentar el fallo:**
   - Qu\u00e9 fall\u00f3
   - C\u00f3mo fall\u00f3
   - Logs relevantes
   - Screenshot

2. **Crear issue en GitHub:**
   - T\u00edtulo descriptivo
   - Pasos para reproducir
   - Resultado esperado vs actual
   - Logs y evidencia

3. **Corregir el defecto:**
   - Implementar soluci\u00f3n m\u00ednima
   - Verificar la correcci\u00f3n
   - Re-ejecutar validaci\u00f3n

---

## \u1f4f9 CONTACTO Y SOPORTE

Si encuentras problemas durante la validaci\u00f3n:

1. **Revisa AUDITORIA_v1.3.md** - Para problemas conocidos y soluciones
2. **Consulta los logs** - build_log.txt, test_log.txt, run_log.txt
3. **Verifica los prerequisitos** - macOS 13+, Xcode 14+, Swift 5.9+

---

## \u2764\ufe0f AGRADECIMIENTOS

Gracias por ejecutar esta validaci\u00f3n. Tu feedback es esencial para:
- Identificar problemas reales
- Mejorar la calidad del c\u00f3digo
- Asegurar que Markdown Drop funcione correctamente en macOS real

---

**Documento generado**: 2024-08-22  
**Versi\u00f3n**: 1.0  
**\u00daltima actualizaci\u00f3n**: 2024-08-22  

---

*"La validaci\u00f3n en entorno real es la \u00faltima prueba de la verdad."* 🍎
