#!/bin/bash

# 🌙 Night Mode Commit Script
# Script para finalizar una sesión de trabajo nocturno y hacer commit

set -e  # Exit on error

# Colores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Funciones de log
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_header() {
    echo -e "\n${BLUE}=== $1 ===${NC}\n"
}

# Verificar que estamos en el directorio correcto
if [ ! -f "Package.swift" ]; then
    log_error "No estás en el directorio de Markdown Drop"
    echo "Ve a: Apps/MarkdownDrop/"
    exit 1
fi

# Leer archivo de sesión
SESSION_FILE="/tmp/night_mode_session_NIGHT-*.txt"
SESSION_FILES=$(ls $SESSION_FILE 2>/dev/null | head -1)

if [ -z "$SESSION_FILES" ]; then
    log_error "No se encontró archivo de sesión"
    echo "¿Olvidaste ejecutar night_mode_start.sh?"
    exit 1
fi

SESSION_FILE=$SESSION_FILES
source "$SESSION_FILE"

log_header "🌙 Finalizando Sesión Nocturna"

echo ""
log_info "Tarea actual: $TASK_ID"
log_info "Nombre: $TASK_NAME"

# Verificar cambios
echo ""
log_info "📊 Cambios realizados:"
echo "---------------------"
git status --short

if [ -z "$(git status --short)" ]; then
    log_warning "No hay cambios para hacer commit"
    read -p "¿Quieres forzar el commit de todos modos? (s/n): " -n 1 -r
    if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
        exit 0
    fi
fi

# Contar líneas cambiadas
echo ""
log_info "📏 Estadísticas:"
echo "----------------"
git diff --stat

# Verificar tests (si estamos en Mac)
if [ "$(uname)" == "Darwin" ]; then
    echo ""
    log_info "🧪 Ejecutando tests..."
    if swift test 2>&1 | grep -q "FAILED"; then
        log_error "❌ Algunos tests fallaron"
        read -p "¿Quieres hacer commit de todos modos? (s/n): " -n 1 -r
        if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
            exit 1
        fi
    else
        log_info "✅ Todos los tests pasaron"
    fi
fi

# Pedir mensaje de commit
read -p "Mensaje de commit (o presiona Enter para usar el predeterminado): " COMMIT_MESSAGE

if [ -z "$COMMIT_MESSAGE" ]; then
    # Generar mensaje predeterminado
    CHANGED_FILES=$(git diff --name-only | wc -l)
    ADDED_LINES=$(git diff --numstat | awk '{sum+=$1} END {print sum}')
    DELETED_LINES=$(git diff --numstat | awk '{sum+=$2} END {print sum}')
    
    COMMIT_MESSAGE="night/${TASK_ID}-${TASK_NAME// /-}"
    
    if [ "$CHANGED_FILES" -gt 0 ]; then
        COMMIT_MESSAGE="${COMMIT_MESSAGE}\n\n"
        COMMIT_MESSAGE="${COMMIT_MESSAGE}Cambios: ${CHANGED_FILES} archivo(s)"
        COMMIT_MESSAGE="${COMMIT_MESSAGE}  +${ADDED_LINES} -${DELETED_LINES}"
    fi
fi

echo ""
log_info "Mensaje de commit:"
echo "-------------------"
echo "$COMMIT_MESSAGE"
echo "-------------------"

read -p "¿Confirmar commit? (s/n): " -n 1 -r
if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
    exit 0
fi

# Hacer commit
echo ""
log_info "✅ Haciendo commit..."
git add .
git commit -m "$COMMIT_MESSAGE"

# Hacer push
echo ""
log_info "✅ Haciendo push..."
git push origin HEAD:main

# Actualizar log de trabajo
WORK_LOG="${PROJECT_DIR}/NIGHT_WORK_LOG.md"
if [ -f "$WORK_LOG" ]; then
    END_TIME=$(date)
    DURATION=$(echo "$END_TIME - $START_TIME" | bc -l 2>/dev/null || echo "desconocido")
    
    echo "" >> "$WORK_LOG"
    echo "**Fin:** $END_TIME" >> "$WORK_LOG"
    echo "**Duración:** $DURATION" >> "$WORK_LOG"
    echo "**Commit:** $(git log -1 --oneline)" >> "$WORK_LOG"
    echo "**Estado:** ✅ Completada" >> "$WORK_LOG"
    echo "" >> "$WORK_LOG"
fi

# Limpiar archivo de sesión
rm "$SESSION_FILE"

# Mostrar siguiente tarea
log_header "🎯 Próxima Tarea"
NEXT_TASK=$(grep -A 20 "### 🔴 Prioridad Alta" "NIGHT_MODE_PLAN.md" | grep -E "^- \[ \]" | head -1)

if [ -z "$NEXT_TASK" ]; then
    NEXT_TASK=$(grep -A 20 "### 🟡 Prioridad Media" "NIGHT_MODE_PLAN.md" | grep -E "^- \[ \]" | head -1)
fi

if [ ! -z "$NEXT_TASK" ]; then
    NEXT_TASK_ID=$(echo "$NEXT_TASK" | grep -oE "NIGHT-[0-9]+")
    NEXT_TASK_NAME=$(echo "$NEXT_TASK" | sed "s/^- \[ \] \*\(\w\+\): //")
    log_info "Siguiente tarea: $NEXT_TASK_ID - $NEXT_TASK_NAME"
    log_info ""
    log_info "Ejecuta: ./scripts/night_mode_start.sh"
else
    log_info "¡Todas las tareas priorizadas están completadas! 🎉"
fi

log_info ""
log_info "✅ Sesión nocturna finalizada con éxito"
log_info "   Tarea: $TASK_ID"
log_info "   Commit: $(git log -1 --oneline)"

exit 0
