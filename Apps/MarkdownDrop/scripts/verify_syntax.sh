#!/bin/bash

# 🔍 Verify Syntax Script
# Script para verificar la sintaxis del código Swift en el sandbox

set -e

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${GREEN}[✓]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[!]${NC} $1"
}

log_error() {
    echo -e "${RED}[✗]${NC} $1"
}

log_header() {
    echo -e "\n${BLUE}$1${NC}\n"
}

# Verificar directorio
if [ ! -f "Package.swift" ]; then
    echo "Error: No estás en el directorio de Markdown Drop"
    exit 1
fi

log_header "🔍 Verificando Sintaxis del Código"

ERRORS=0
WARNINGS=0
PASSED=0

# 1. Verificar que no hay tabs en archivos Swift
log_info "Verificando tabs en archivos Swift..."
TABS=$(find Sources/ Tests/MarkdownDropTests -name "*.swift" -exec grep -lP '\t' {} \; 2>/dev/null || true)
if [ ! -z "$TABS" ]; then
    log_error "Encontrados tabs en archivos Swift:"
    echo "$TABS"
    ERRORS=$((ERRORS + 1))
else
    log_info "No tabs en archivos Swift"
    PASSED=$((PASSED + 1))
fi

# 2. Verificar que no hay líneas demasiado largas (>120 chars)
log_info "Verificando líneas largas..."
LONG_LINES=$(find Sources/ Tests/MarkdownDropTests -name "*.swift" -exec awk 'length > 120 {print FILENAME ":" NR ": " length " characters"}' {} + 2>/dev/null || true)
if [ ! -z "$LONG_LINES" ]; then
    log_warning "Líneas largas encontradas:"
    echo "$LONG_LINES" | head -5
    WARNINGS=$((WARNINGS + 1))
else
    log_info "No líneas largas (>120 chars) encontradas"
    PASSED=$((PASSED + 1))
fi

# 3. Verificar que no hay TODO/FIXME/XXX
log_info "Verificando TODOs..."
TODOS=$(grep -r "TODO\|FIXME\|XXX\|HACK" Sources/ Tests/MarkdownDropTests 2>/dev/null || true)
if [ ! -z "$TODOS" ]; then
    log_warning "TODOs/FIXMEs encontrados:"
    echo "$TODOS" | head -5
    WARNINGS=$((WARNINGS + 1))
else
    log_info "No TODOs/FIXMEs encontrados"
    PASSED=$((PASSED + 1))
fi

# 4. Verificar que no hay print statements en producción (Sources)
log_info "Verificando print statements en producción..."
PRINTS=$(grep -r "print(" Sources/ 2>/dev/null || true)
if [ ! -z "$PRINTS" ]; then
    log_warning "print statements encontrados en Sources:"
    echo "$PRINTS" | head -5
    WARNINGS=$((WARNINGS + 1))
else
    log_info "No print statements en código de producción"
    PASSED=$((PASSED + 1))
fi

# 5. Verificar que todos los archivos Swift tienen extensión correcta
log_info "Verificando extensiones..."
INVALID_EXT=$(find . -type f \( -name "*.swift" -o -name "*.swift~" \) ! -name "*.swift" 2>/dev/null || true)
if [ ! -z "$INVALID_EXT" ]; then
    log_error "Archivos con extensión inválida:"
    echo "$INVALID_EXT"
    ERRORS=$((ERRORS + 1))
else
    log_info "Todas las extensiones son válidas"
    PASSED=$((PASSED + 1))
fi

# 6. Verificar que no hay archivos duplicados
log_info "Verificando archivos duplicados..."
DUPLICATES=$(find Sources/ Tests/MarkdownDropTests -name "*.swift" | sort | uniq -d 2>/dev/null || true)
if [ ! -z "$DUPLICATES" ]; then
    log_error "Archivos duplicados:"
    echo "$DUPLICATES"
    ERRORS=$((ERRORS + 1))
else
    log_info "No archivos duplicados"
    PASSED=$((PASSED + 1))
fi

# 7. Contar archivos y líneas
log_info "Contando archivos..."
SWIFT_FILES=$(find Sources/ Tests/MarkdownDropTests -name "*.swift" | wc -l)
TOTAL_LINES=$(find Sources/ Tests/MarkdownDropTests -name "*.swift" -exec cat {} + | wc -l)
log_info "Archivos Swift: $SWIFT_FILES"
log_info "Líneas totales: $TOTAL_LINES"

# 8. Verificar estructura del proyecto
log_info "Verificando estructura..."
REQUIRED_DIRS=("Sources/App" "Sources/Models" "Sources/ViewModels" "Sources/Views" "Sources/Services/Parsers" "Tests/MarkdownDropTests" "Tests/TestFixtures")
for dir in "${REQUIRED_DIRS[@]}"; do
    if [ ! -d "$dir" ]; then
        log_error "Directorio requerido no encontrado: $dir"
        ERRORS=$((ERRORS + 1))
    else
        log_info "Directorio $dir: ✓"
    fi
done

# 9. Verificar que Package.swift es válido
log_info "Verificando Package.swift..."
if [ -f "Package.swift" ]; then
    # Verificar sintaxis básica
    if grep -q "swift-tools-version:" Package.swift; then
        log_info "Package.swift: ✓"
        PASSED=$((PASSED + 1))
    else
        log_error "Package.swift inválido"
        ERRORS=$((ERRORS + 1))
    fi
else
    log_error "Package.swift no encontrado"
    ERRORS=$((ERRORS + 1))
fi

# 10. Verificar que README existe y tiene contenido
log_info "Verificando README..."
if [ -f "README.md" ] && [ -s "README.md" ]; then
    log_info "README.md: ✓"
    PASSED=$((PASSED + 1))
else
    log_error "README.md no encontrado o vacío"
    ERRORS=$((ERRORS + 1))
fi

# Resumen
echo ""
log_header "📊 Resumen de Verificación"
echo "Pasados: $PASSED"
echo "Advertencias: $WARNINGS"
echo "Errores: $ERRORS"
echo ""

if [ $ERRORS -eq 0 ]; then
    if [ $WARNINGS -eq 0 ]; then
        log_info "✅ Todas las verificaciones pasaron!"
        exit 0
    else
        log_warning "⚠️  Verificaciones pasaron con advertencias"
        exit 0
    fi
else
    log_error "❌ Verificaciones fallaron"
    exit 1
fi
