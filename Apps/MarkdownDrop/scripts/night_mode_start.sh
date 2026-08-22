#!/bin/bash

# 🌙 Night Mode Start Script
# Script para iniciar una sesión de trabajo nocturno en Markdown Drop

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

# Mostrar información inicial
log_header "🌙 Iniciando Modo Nocturno - Markdown Drop"

# Leer configuración
echo "Cargando configuración..."
PROJECT_DIR=$(pwd)
BACKLOG_FILE="${PROJECT_DIR}/NIGHT_MODE_PLAN.md"
WORK_LOG="${PROJECT_DIR}/NIGHT_WORK_LOG.md"

if [ ! -f "$BACKLOG_FILE" ]; then
    log_error "No se encontró el backlog: $BACKLOG_FILE"
    exit 1
fi

# Mostrar estado actual
echo ""
log_info "📊 Estado del Proyecto:"
echo "--------------------"
git log --oneline -1 --pretty=format:"Último commit: %h %s"
echo ""
git status --short | head -5 || echo "No hay cambios pendientes"
echo ""

# Mostrar tareas pendientes
echo ""
log_info "📋 Tareas Pendientes (Prioridad Alta):"
echo "------------------------------------"
grep -A 10 "### 🔴 Prioridad Alta" "$BACKLOG_FILE" | grep -E "^- \[ " | head -5

echo ""

# Seleccionar tarea
log_header "Seleccionando próxima tarea"

# Buscar la primera tarea pendiente de prioridad alta
NEXT_TASK=$(grep -A 20 "### 🔴 Prioridad Alta" "$BACKLOG_FILE" | grep -E "^- \[ \]" | head -1)

if [ -z "$NEXT_TASK" ]; then
    log_warning "No hay tareas de prioridad alta pendientes"
    NEXT_TASK=$(grep -A 20 "### 🟡 Prioridad Media" "$BACKLOG_FILE" | grep -E "^- \[ \]" | head -1)
    
    if [ -z "$NEXT_TASK" ]; then
        log_warning "No hay tareas de prioridad media pendientes"
        NEXT_TASK=$(grep -A 20 "### 🟢 Prioridad Baja" "$BACKLOG_FILE" | grep -E "^- \[ \]" | head -1)
    fi
fi

if [ -z "$NEXT_TASK" ]; then
    log_error "No hay tareas pendientes en el backlog"
    exit 1
fi

# Extraer el ID de la tarea
TASK_ID=$(echo "$NEXT_TASK" | grep -oE "NIGHT-[0-9]+")
TASK_NAME=$(echo "$NEXT_TASK" | sed "s/^- \[ \] \*\(\w\+\): //")

echo ""
log_info "🎯 Próxima tarea: $TASK_ID"
log_info "   Nombre: $TASK_NAME"

# Mostrar detalles de la tarea
echo ""
log_info "📝 Detalles de la tarea:"
echo "----------------------"
grep -A 15 "$TASK_ID:" "$BACKLOG_FILE" | head -15

# Preguntar si se quiere iniciar la tarea
read -p "¿Quieres iniciar la tarea $TASK_ID: $TASK_NAME? (s/n): " -n 1 -r
if [[ ! $REPLY =~ ^[SsYy]$ ]]; then
    log_info "Tarea no iniciada"
    exit 0
fi

# Iniciar la tarea
echo ""
log_header "🚀 Iniciando $TASK_ID: $TASK_NAME"

# Registrar inicio en el log
echo "" >> "$WORK_LOG"
echo "## Sesión $(date +%Y-%m-%d) - $(date +%H:%M:%S)" >> "$WORK_LOG"
echo "**Tarea:** $TASK_ID: $TASK_NAME" >> "$WORK_LOG"
echo "**Inicio:** $(date)" >> "$WORK_LOG"
echo "**Estado:** En progreso" >> "$WORK_LOG"
echo "" >> "$WORK_LOG"

# Mostrar comandos útiles
echo ""
log_info "💡 Comandos útiles para esta sesión:"
echo "-----------------------------------"
echo "  git status                    # Ver estado de Git"
echo "  git diff --stat              # Ver cambios"
echo "  find Sources -name '*.swift' # Listar archivos Swift"
echo "  grep -r 'TODO' Sources/      # Buscar TODOs"
echo "  swift test                   # Ejecutar tests (en Mac)"
echo ""

# Mostrar recordatorio de workflow
echo ""
log_info "📋 Recordatorio de workflow:"
echo "----------------------------"
echo "1. Implementar código"
echo "2. Añadir tests"
echo "3. Verificar sintaxis"
echo "4. Hacer commit"
echo "5. Hacer push"
echo "6. Actualizar log"
echo ""

# Crear archivo temporal para tracking de la sesión
SESSION_FILE="/tmp/night_mode_session_${TASK_ID}.txt"
echo "TASK_ID=$TASK_ID" > "$SESSION_FILE"
echo "TASK_NAME=$TASK_NAME" >> "$SESSION_FILE"
echo "START_TIME=$(date)" >> "$SESSION_FILE"

log_info "✅ Sesión iniciada"
log_info "   Archivo de sesión: $SESSION_FILE"
log_info "   Tarea: $TASK_ID"
log_info ""
log_info "¡Buena suerte! 🌙✨"

exit 0
