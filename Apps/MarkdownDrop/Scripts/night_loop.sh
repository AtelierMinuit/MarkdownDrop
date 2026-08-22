#!/bin/bash

# Night Loop Script - Continuous Testing & Building for Markdown Drop
# Usage: ./night_loop.sh [start|stop|status|test|build]
# This script runs in a continuous loop, testing and building the project

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_FILE="$PROJECT_DIR/night_loop.log"
PID_FILE="$PROJECT_DIR/night_loop.pid"
INTERVAL=${INTERVAL:-60}  # Default: 60 seconds
MAX_ITERATIONS=${MAX_ITERATIONS:-1000}  # Safety limit

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging
log() {
    echo "[$(date +'%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] ✅ $1${NC}" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[$(date +'%Y-%m-%d %H:%M:%S')] ❌ $1${NC}" | tee -a "$LOG_FILE"
}

log_warning() {
    echo -e "${YELLOW}[$(date +'%Y-%m-%d %H:%M:%S')] ⚠️ $1${NC}" | tee -a "$LOG_FILE"
}

log_info() {
    echo -e "${BLUE}[$(date +'%Y-%m-%d %H:%M:%S')] ℹ $1${NC}" | tee -a "$LOG_FILE"
}

# Check if running
is_running() {
    if [ -f "$PID_FILE" ]; then
        PID=$(cat "$PID_FILE")
        if ps -p "$PID" > /dev/null 2>&1; then
            return 0
        else
            # Clean up stale PID file
            rm -f "$PID_FILE"
        fi
    fi
    return 1
}

# Build the project
build_project() {
    log_info "Building Markdown Drop..."
    cd "$PROJECT_DIR"
    
    if [ -f "Package.swift" ]; then
        if swift build --configuration release 2>&1 | tee -a "$LOG_FILE"; then
            log_success "Build successful"
            return 0
        else
            log_error "Build failed"
            return 1
        fi
    else
        log_warning "No Package.swift found, skipping build"
        return 0
    fi
}

# Run tests
test_project() {
    log_info "Running tests..."
    cd "$PROJECT_DIR"
    
    if [ -f "Package.swift" ]; then
        TEST_OUTPUT=$(swift test --configuration debug 2>&1 | tee -a "$LOG_FILE")
        
        if echo "$TEST_OUTPUT" | grep -q "Test Suite.*passed"; then
            PASSED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* passed" | head -1 | awk '{print $1}')
            FAILED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* failed" | head -1 | awk '{print $1}')
            
            if [ "$FAILED" = "" ] || [ "$FAILED" = "0" ]; then
                log_success "All tests passed ($PASSED passed)"
                return 0
            else
                log_error "Tests failed ($FAILED failed)"
                return 1
            fi
        else
            log_error "Tests failed"
            return 1
        fi
    else
        log_warning "No Package.swift found, skipping tests"
        return 0
    fi
}

# Check syntax
check_syntax() {
    log_info "Checking Swift syntax..."
    cd "$PROJECT_DIR"
    
    SYNTAX_ERRORS=0
    for file in $(find . -name "*.swift" -path "*/MarkdownDrop/*"); do
        if swiftc -parse "$file" 2>&1 | grep -q "error:"; then
            log_error "Syntax error in $file"
            SYNTAX_ERRORS=$((SYNTAX_ERRORS + 1))
        fi
    done
    
    if [ $SYNTAX_ERRORS -eq 0 ]; then
        log_success "No syntax errors found"
        return 0
    else
        log_error "Found $SYNTAX_ERRORS syntax errors"
        return 1
    fi
}

# Count metrics
count_metrics() {
    log_info "Counting project metrics..."
    cd "$PROJECT_DIR"
    
    SWIFT_FILES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" | wc -l)
    TOTAL_LINES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" -exec wc -l {} \; | awk '{sum += $1} END {print sum}')
    TEST_COUNT=$(find . -name "*Tests.swift" -path "*/MarkdownDrop/*" -exec grep -c "func test" {} \; | awk '{sum += $1} END {print sum}')
    
    log_info "Metrics: $SWIFT_FILES Swift files, $TOTAL_LINES lines, $TEST_COUNT tests"
    
    # Update metrics in README if exists
    if [ -f "README.md" ]; then
        sed -i.bak "s/\| Tests \| [0-9]* \|/\| Tests \| $TEST_COUNT \|/g" README.md
        sed -i.bak "s/\| Lines \| [0-9]* \|/\| Lines \| $TOTAL_LINES \|/g" README.md
        sed -i.bak "s/\| Files \| [0-9]* \|/\| Files \| $SWIFT_FILES \|/g" README.md
        rm -f README.md.bak
    fi
}

# Main loop
run_loop() {
    log "Starting Night Loop (PID: $$)"
    echo $$ > "$PID_FILE"
    
    ITERATION=0
    SUCCESS_COUNT=0
    FAILURE_COUNT=0
    
    while [ $ITERATION -lt $MAX_ITERATIONS ]; do
        ITERATION=$((ITERATION + 1))
        log_info "=== Iteration $ITERATION/$MAX_ITERATIONS ==="
        
        # Check syntax first
        if ! check_syntax; then
            FAILURE_COUNT=$((FAILURE_COUNT + 1))
            if [ $FAILURE_COUNT -ge 3 ]; then
                log_error "Too many consecutive failures, stopping loop"
                break
            fi
            sleep $INTERVAL
            continue
        fi
        
        # Build
        if ! build_project; then
            FAILURE_COUNT=$((FAILURE_COUNT + 1))
            sleep $INTERVAL
            continue
        fi
        
        # Test
        if ! test_project; then
            FAILURE_COUNT=$((FAILURE_COUNT + 1))
            sleep $INTERVAL
            continue
        fi
        
        # Count metrics
        count_metrics
        
        SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
        FAILURE_COUNT=0
        
        log_success "Iteration $ITERATION completed successfully (Success: $SUCCESS_COUNT, Failure: $FAILURE_COUNT)"
        
        # Wait for next iteration
        sleep $INTERVAL
    done
    
    log "Night Loop completed after $ITERATION iterations"
    rm -f "$PID_FILE"
}

# Main
case "$1" in
    start)
        if is_running; then
            log_warning "Night Loop is already running (PID: $(cat $PID_FILE))"
            exit 1
        fi
        log "Starting Night Loop with interval=$INTERVAL, max_iterations=$MAX_ITERATIONS"
        run_loop
        ;;
    stop)
        if is_running; then
            PID=$(cat "$PID_FILE")
            log "Stopping Night Loop (PID: $PID)"
            kill -TERM "$PID" 2>/dev/null || true
            rm -f "$PID_FILE"
            log_success "Night Loop stopped"
        else
            log_warning "Night Loop is not running"
        fi
        ;;
    status)
        if is_running; then
            PID=$(cat "$PID_FILE")
            log_success "Night Loop is running (PID: $PID)"
            log_info "Log file: $LOG_FILE"
            tail -20 "$LOG_FILE"
        else
            log_warning "Night Loop is not running"
        fi
        ;;
    test)
        test_project
        ;;
    build)
        build_project
        ;;
    metrics)
        count_metrics
        ;;
    *)
        echo "Usage: $0 [start|stop|status|test|build|metrics]"
        echo ""
        echo "Commands:"
        echo "  start    - Start continuous testing loop"
        echo "  stop     - Stop the running loop"
        echo "  status   - Show loop status"
        echo "  test     - Run tests once"
        echo "  build    - Build project once"
        echo "  metrics  - Show project metrics"
        echo ""
        echo "Environment Variables:"
        echo "  INTERVAL        - Seconds between iterations (default: 60)"
        echo "  MAX_ITERATIONS - Maximum iterations (default: 1000)"
        exit 1
        ;;
esac
