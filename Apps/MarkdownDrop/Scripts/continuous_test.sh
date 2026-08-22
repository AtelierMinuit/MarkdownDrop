#!/bin/bash

# Continuous Test Script for Markdown Drop
# Runs all tests in a loop until interrupted or tests fail

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_FILE="$PROJECT_DIR/continuous_test.log"
START_TIME=$(date +%s)

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log() {
    echo "[$(date +'%H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

log_success() {
    echo -e "${GREEN}[$(date +'%H:%M:%S')] ✅ $1${NC}" | tee -a "$LOG_FILE"
}

log_error() {
    echo -e "${RED}[$(date +'%H:%M:%S')] ❌ $1${NC}" | tee -a "$LOG_FILE"
}

# Function to run all tests
run_all_tests() {
    log "Running all Markdown Drop tests..."
    
    cd "$PROJECT_DIR"
    
    # Check if Package.swift exists
    if [ ! -f "Package.swift" ]; then
        log_error "Package.swift not found"
        return 1
    fi
    
    # Run Swift tests
    log "Running Swift Package Manager tests..."
    TEST_OUTPUT=$(swift test --configuration debug 2>&1)
    TEST_RESULT=$?
    
    echo "$TEST_OUTPUT" | tee -a "$LOG_FILE"
    
    if [ $TEST_RESULT -eq 0 ]; then
        # Count passed tests
        PASSED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* passed" | head -1 | awk '{print $1}' || echo "0")
        log_success "All tests passed ($PASSED tests)"
        return 0
    else
        FAILED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* failed" | head -1 | awk '{print $1}' || echo "0")
        log_error "Tests failed ($FAILED failed)"
        return 1
    fi
}

# Function to check syntax
check_syntax() {
    log "Checking Swift syntax..."
    
    cd "$PROJECT_DIR"
    
    SYNTAX_ERRORS=0
    for file in $(find . -name "*.swift" -path "*/MarkdownDrop/*" 2>/dev/null); do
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

# Function to count metrics
show_metrics() {
    cd "$PROJECT_DIR"
    
    SWIFT_FILES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" | wc -l)
    TOTAL_LINES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" -exec wc -l {} \; 2>/dev/null | awk '{sum += $1} END {print sum}')
    TEST_COUNT=$(find . -name "*Tests.swift" -path "*/MarkdownDrop/*" -exec grep -c "func test" {} \; 2>/dev/null | awk '{sum += $1} END {print sum}')
    
    ELAPSED=$(( $(date +%s) - START_TIME ))
    HOURS=$((ELAPSED / 3600))
    MINUTES=$(( (ELAPSED % 3600) / 60 ))
    SECONDS=$((ELAPSED % 60))
    
    echo ""
    echo "========================================"
    echo "  Markdown Drop - Continuous Test"
    echo "========================================"
    echo "  Uptime: ${HOURS}h ${MINUTES}m ${SECONDS}s"
    echo "  Swift Files: $SWIFT_FILES"
    echo "  Total Lines: $TOTAL_LINES"
    echo "  Tests: $TEST_COUNT"
    echo "========================================"
    echo ""
}

# Main loop
main() {
    log "Starting Continuous Test Mode"
    log "Project: $PROJECT_DIR"
    log "Log: $LOG_FILE"
    log "Press Ctrl+C to stop"
    echo ""
    
    # Initial check
    check_syntax || exit 1
    show_metrics
    
    # Run tests in loop
    TEST_RUNS=0
    SUCCESS_RUNS=0
    FAILURE_RUNS=0
    
    while true; do
        TEST_RUNS=$((TEST_RUNS + 1))
        log "=== Test Run #$TEST_RUNS ==="
        
        if run_all_tests; then
            SUCCESS_RUNS=$((SUCCESS_RUNS + 1))
            FAILURE_RUNS=0
        else
            FAILURE_RUNS=$((FAILURE_RUNS + 1))
            log_error "Consecutive failures: $FAILURE_RUNS"
            
            if [ $FAILURE_RUNS -ge 3 ]; then
                log_error "Too many consecutive failures, exiting"
                exit 1
            fi
        fi
        
        show_metrics
        echo ""
        
        # Wait before next run
        sleep 60
    done
}

# Handle signals
trap 'log "Received interrupt signal, exiting..."; exit 0' INT TERM

# Start
main "$@"
