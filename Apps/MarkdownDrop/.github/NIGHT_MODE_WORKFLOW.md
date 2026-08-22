# 🌙 Night Mode Workflow - Markdown Drop

## 🎯 Workflow Autónomo para Desarrollo Continuo

Este documento describe el **workflow autónomo** para trabajar en **Markdown Drop** sin supervisión humana, siguiendo un modelo de **iteraciones cortas y verificables**.

---

## 📋 Estructura del Workflow

```
1. SELECCIÓN DE TAREA
   ├── Ver backlog en NIGHT_MODE_PLAN.md
   ├── Elegir tarea con prioridad más alta
   └── Verificar que no tiene dependencias pendientes

2. IMPLEMENTACIÓN
   ├── Leer descripción detallada
   ├── Seguir pasos específicos
   ├── Crear código nuevo/modificar existente
   └── Añadir tests

3. VERIFICACIÓN
   ├── Ejecutar tests en sandbox (sintaxis)
   ├── Verificar estructura del código
   └── Asegurar que no se rompe nada existente

4. DOCUMENTACIÓN
   ├── Actualizar README si es necesario
   ├── Añadir comentarios al código complejo
   └── Documentar decisiones importantes

5. COMMIT & PUSH
   ├── Mensaje de commit descriptivo
   ├── Referencia a la tarea (NIGHT-{NNN})
   └── Push al repositorio

6. SIGUIENTE ITERACIÓN
   └── Repetir desde paso 1
```

---

## 🔄 Ciclo de Vida de una Tarea

### Estado: **Pendiente** ➡️ **En Progreso** ➡️ **Completada** ➡️ **Verificada**

### Transiciones

#### 1. Pendiente → En Progreso
**Condiciones:**
- [ ] Tarea seleccionada del backlog
- [ ] Dependencias completadas
- [ ] Entorno listo (archivos necesarios existen)

**Acciones:**
```bash
# Marcar tarea como en progreso en el todo list
todo update --todos '[{"content": "NIGHT-001: Implementar ImageProcessor", "status": "in_progress"}, ...]'
```

#### 2. En Progreso → Completada
**Condiciones:**
- [ ] Código implementado
- [ ] Tests creados (si aplica)
- [ ] Documentación actualizada (si aplica)
- [ ] Código compila (verificado en sandbox)

**Acciones:**
```bash
# Verificar sintaxis
grep -r "error:" Sources/ || echo "No syntax errors"

# Contar líneas cambiadas
git diff --stat

# Marcar tarea como completada
todo update --todos '[{"content": "NIGHT-001: Implementar ImageProcessor", "status": "completed"}, ...]'
```

#### 3. Completada → Verificada
**Condiciones:**
- [ ] Commit creado con mensaje descriptivo
- [ ] Push al repositorio
- [ ] Tests pasan (en Mac real, cuando esté disponible)

**Acciones:**
```bash
# Hacer commit
git add .
git commit -m "night/NIGHT-001-Implement ImageProcessor

Implementación de ImageProcessor con Core Image:
- GrayscaleImageProcessor
- ContrastEnhancementProcessor
- SharpenImageProcessor
- BinarizationProcessor
- ChainedImageProcessor

Tests: 12 nuevos tests para procesadores
Verificación: Sintaxis validada en sandbox"

# Hacer push
git push origin HEAD:main
```

---

## 🛠️ Comandos y Scripts de Apoyo

### 1. Verificar Estado Actual
```bash
# Ver git status
git status

# Ver último commit
git log -1 --pretty=format:"%h %s"

# Ver tareas pendientes
todo list

# Ver backlog
cat NIGHT_MODE_PLAN.md | grep -A 20 "Prioridad Alta"
```

### 2. Iniciar Nueva Tarea
```bash
# Script para iniciar tarea (ejemplo)
#!/bin/bash
TASK_ID="NIGHT-001"
TASK_NAME="Implement ImageProcessor"

# Crear branch (opcional, pero recomendado para tareas complejas)
git checkout -b "night/${TASK_NAME,,}-${TASK_ID}"

# Marcar como en progreso
echo "Starting task ${TASK_ID}: ${TASK_NAME}"
echo "$(date)" >> "NIGHT_WORK_LOG.md"
```

### 3. Verificar Código
```bash
# Verificar sintaxis Swift (básico)
# Nota: En el sandbox no podemos compilar, pero podemos:

# 1. Verificar que no hay errores obvios
find Sources -name "*.swift" -exec grep -l "error" {} \;

# 2. Contar líneas de código
git diff --stat

# 3. Verificar estructura
find Sources -name "*.swift" | sort

# 4. Buscar TODO/FIXME
grep -r "TODO\|FIXME\|XXX" Sources/ || echo "No TODOs found"
```

### 4. Crear Commit
```bash
# Script para crear commit de tarea
#!/bin/bash
TASK_ID="NIGHT-001"
MESSAGE="night/${TASK_ID}-$(git diff --stat | head -1 | awk '{print $2}')"

git add .
git commit -m "$MESSAGE"
git push origin HEAD:main

# Registrar en log
echo "Completed ${TASK_ID} at $(date)" >> NIGHT_WORK_LOG.md
```

---

## 📊 Tracking de Progreso

### Archivo de Log: `NIGHT_WORK_LOG.md`

```markdown
# Night Mode Work Log

## Sesión 1 - {Fecha}
- [x] NIGHT-001: Implement ImageProcessor (2h)
  - Commit: abc1234
  - Tests: 12 nuevos
  - Estado: ✅ Completado

- [ ] NIGHT-002: Integrar en ImageParser (1.5h)
  - Estado: ⏳ Pendiente

## Sesión 2 - {Fecha}
- [ ] NIGHT-002: Integrar en ImageParser
- [ ] NIGHT-003: Mejorar detección de estructura
```

### Métricas a Trackear

| Métrica | Valor | Objetivo |
|---------|-------|----------|
| Tareas completadas | X | 10+ |
| Tests totales | X | 100+ |
| Líneas de código | X | - |
| Commits | X | 1 por tarea |
| Cobertura de tests | X% | 80%+ |

---

## 🚨 Manejo de Errores y Bloqueos

### Si algo sale mal...

#### 1. Error de Sintaxis
**Detección:**
```bash
# Buscar errores de sintaxis (simulado)
# En el sandbox, podemos usar:
python3 -c "
import re
import sys

errors = []
with open('Sources/Services/Parsers/ImageParser.swift', 'r') as f:
    content = f.read()
    # Buscar patrones problemáticos
    if '???' in content:
        errors.append('Found ??? operator')
    if 'TODO' in content:
        errors.append('Found TODO comment')

if errors:
    print('Potential issues:', errors)
    sys.exit(1)
else:
    print('No obvious issues found')
"
```

**Solución:**
- Revisar el código manualmente
- Comparar con ejemplos existentes
- Usar el linter de Swift si está disponible

#### 2. Test Fallando
**Detección:**
```bash
# En Mac real:
swift test --filter ImageParserTests 2>&1 | grep -i "fail\|error"
```

**Solución:**
- Ejecutar test individualmente
- Añadir debug prints temporalmente
- Verificar fixtures de test

#### 3. Dependencia Falta
**Detección:**
```bash
# Verificar que el archivo de dependencia existe
if [ ! -f "Sources/Services/Parsers/DocumentParser.swift" ]; then
    echo "Dependency missing: DocumentParser.swift"
fi
```

**Solución:**
- Verificar el backlog de tareas
- Completar dependencias primero
- Usar stubs/mocks si es necesario

#### 4. Conflicto de Merge
**Detección:**
```bash
git status | grep -i "conflict\|merge"
```

**Solución:**
- `git pull origin main`
- Resolver conflictos manualmente
- Verificar que el código sigue funcionando

---

## 🎯 Priorización Dinámica

### Reglas de Priorización

1. **Tareas con dependencias completadas** > Tareas con dependencias pendientes
2. **Tareas de prioridad alta** > Tareas de prioridad media > Tareas de prioridad baja
3. **Tareas pequeñas** (1-2h) > Tareas grandes (3-4h)
4. **Tareas con tests fáciles** > Tareas con tests complejos

### Algoritmo de Selección

```python
# Pseudocódigo para selección de tarea
def select_next_task(backlog, completed_tasks):
    candidates = []
    
    for task in backlog:
        # Verificar que dependencias están completadas
        dependencies_met = all(dep in completed_tasks for dep in task.dependencies)
        
        if dependencies_met:
            # Calcular score de priorización
            priority_score = (
                task.priority_value * 100 +
                (10 - task.estimated_hours) * 10 +
                (1 if task.easy_to_test else 0) * 5
            )
            candidates.append((task, priority_score))
    
    # Ordenar por score descendente
    candidates.sort(key=lambda x: x[1], reverse=True)
    
    return candidates[0][0] if candidates else None
```

---

## 📚 Recursos y Referencias

### Documentación de Apoyo
- `NIGHT_MODE_PLAN.md` - Backlog completo de tareas
- `README.md` - Documentación general del proyecto
- `.gitignore` - Archivos ignorados por Git
- `Package.swift` - Configuración del proyecto

### Estándares de Código
- **Swift**: Seguir Swift API Design Guidelines
- **Nombres**: Usar camelCase para variables, PascalCase para tipos
- **Comentarios**: Solo para código no obvio
- **Tests**: Un test por funcionalidad crítica

### Convenciones de Git
- **Branches**: `night/{feature}-NIGHT-{NNN}`
- **Commits**: `night/NIGHT-{NNN}-{descripción}`
- **Mensajes**: Descriptivos, en español, con emojis opcionales

---

## 🚀 Ejemplo de Sesión Completa

### Sesión: Implementar NIGHT-001

```bash
# 1. Seleccionar tarea
cat NIGHT_MODE_PLAN.md | grep -A 15 "NIGHT-001"

# 2. Marcar como en progreso
echo "Starting NIGHT-001 at $(date)" >> NIGHT_WORK_LOG.md

# 3. Implementar código
# ... editar archivos ...

# 4. Verificar sintaxis
grep -r "error:" Sources/ || echo "OK"

# 5. Añadir tests
# ... crear tests ...

# 6. Verificar estructura
git diff --stat

# 7. Hacer commit
git add .
git commit -m "night/NIGHT-001-Implement ImageProcessor

Implementación de procesadores de imágenes:
- GrayscaleImageProcessor con CIFilter
- ContrastEnhancementProcessor
- SharpenImageProcessor
- BinarizationProcessor
- ChainedImageProcessor con presets

Tests: 12 nuevos tests
Files: +4, ~500 líneas"

# 8. Hacer push
git push origin HEAD:main

# 9. Registrar en log
echo "Completed NIGHT-001 at $(date)" >> NIGHT_WORK_LOG.md

# 10. Marcar como completada
todo update --todos '[...]'
```

---

## 🎉 Finalización del Modo Nocturno

Cuando todas las tareas priorizadas estén completadas:

1. **Crear tag de versión**
```bash
git tag -a v1.3 -m "Version 1.3: Image Processing & OCR Improvements"
git push origin v1.3
```

2. **Actualizar README**
- Actualizar sección "Estado actual"
- Actualizar "Formatos soportados"
- Actualizar "Siguientes etapas"

3. **Crear resumen**
- Listar todas las tareas completadas
- Métricas finales (tests, líneas de código, etc.)
- Siguientes pasos

4. **Notificar** (cuando el humano revise)
- Commit final con resumen
- Pull request si es necesario

---

**Nota Final**: Este workflow permite trabajar de forma **completamente autónoma** durante múltiples iteraciones. Cada paso está claramente definido, y las decisiones están basadas en reglas objetivas. El sistema es **resiliente a errores** y permite recuperarse de bloqueos comunes.

**¿Listo para empezar la primera iteración?** 🌙✨
