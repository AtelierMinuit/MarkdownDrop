#!/bin/bash

# Auto Build & Test Script for Markdown Drop
# Automatically builds and tests the project in a loop

set -e

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG_DIR="$PROJECT_DIR/Logs"
LOG_FILE="$LOG_DIR/auto_build_test_$(date +%Y%m%d_%H%M%S).log"

# Create log directory
mkdir -p "$LOG_DIR"

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
MAGENTA='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m'

# Initialize log
init_log() {
    echo "========================================" | tee -a "$LOG_FILE"
    echo "  Markdown Drop - Auto Build & Test" | tee -a "$LOG_FILE"
    echo "  Started: $(date)" | tee -a "$LOG_FILE"
    echo "  Project: $PROJECT_DIR" | tee -a "$LOG_FILE"
    echo "========================================" | tee -a "$LOG_FILE"
    echo "" | tee -a "$LOG_FILE"
}

# Log functions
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

# Check if Swift is available
check_swift() {
    if command -v swift &> /dev/null; then
        log_success "Swift found: $(swift --version 2>&1 | head -1)"
        return 0
    else
        log_error "Swift not found"
        return 1
    fi
}

# Clean build
clean_build() {
    log_info "Cleaning build artifacts..."
    cd "$PROJECT_DIR"
    
    if [ -d ".build" ]; then
        rm -rf .build
        log_success "Build directory cleaned"
    fi
}

# Build project
build_project() {
    log_info "Building Markdown Drop..."
    cd "$PROJECT_DIR"
    
    START_BUILD=$(date +%s)
    
    if swift build --configuration release 2>&1 | tee -a "$LOG_FILE"; then
        END_BUILD=$(date +%s)
        BUILD_TIME=$((END_BUILD - START_BUILD))
        log_success "Build successful in ${BUILD_TIME}s"
        return 0
    else
        log_error "Build failed"
        return 1
    fi
}

# Run tests
test_project() {
    log_info "Running tests..."
    cd "$PROJECT_DIR"
    
    START_TEST=$(date +%s)
    TEST_OUTPUT=$(swift test --configuration debug 2>&1 | tee -a "$LOG_FILE")
    TEST_RESULT=$?
    END_TEST=$(date +%s)
    TEST_TIME=$((END_TEST - START_TEST))
    
    if [ $TEST_RESULT -eq 0 ]; then
        PASSED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* passed" | head -1 | awk '{print $1}' || echo "0")
        EXECUTED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* executed" | head -1 | awk '{print $1}' || echo "0")
        log_success "All tests passed ($PASSED/$EXECUTED) in ${TEST_TIME}s"
        return 0
    else
        FAILED=$(echo "$TEST_OUTPUT" | grep -o "[0-9]* failed" | head -1 | awk '{print $1}' || echo "0")
        log_error "Tests failed ($FAILED failed) in ${TEST_TIME}s"
        return 1
    fi
}

# Check syntax
check_syntax() {
    log_info "Checking Swift syntax..."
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

# Show metrics
show_metrics() {
    cd "$PROJECT_DIR"
    
    SWIFT_FILES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" | wc -l)
    TOTAL_LINES=$(find . -name "*.swift" -path "*/MarkdownDrop/*" -exec wc -l {} \; 2>/dev/null | awk '{sum += $1} END {print sum}')
    TEST_COUNT=$(find . -name "*Tests.swift" -path "*/MarkdownDrop/*" -exec grep -c "func test" {} \; 2>/dev/null | awk '{sum += $1} END {print sum}')
    
    log_info "Metrics: Files=$SWIFT_FILES, Lines=$TOTAL_LINES, Tests=$TEST_COUNT"
}

# Main execution
main() {
    # Initialize
    init_log
    check_swift || exit 1
    show_metrics
    
    # Parse arguments
    MODE="loop"
    INTERVAL=60
    MAX_RUNS=1000
    
    while getopts "m:i:r:" opt; do
        case $opt in
            m)
                MODE="$OPTARG"
                ;;
            i)
                INTERVAL="$OPTARG"
                ;;
            r)
                MAX_RUNS="$OPTARG"
                ;;
            *)
                echo "Usage: $0 [-m mode] [-i interval] [-r max_runs]"
                echo "  -m mode     : loop, once, build, test"
                echo "  -i interval : seconds between runs (default: 60)"
                echo "  -r max_runs: maximum number of runs (default: 1000)"
                exit 1
                ;;
        esac
    done
    
    log_info "Mode: $MODE, Interval: $INTERVAL, Max Runs: $MAX_RUNS"
    
    case "$MODE" in
        once)
            # Run once
            clean_build
            check_syntax || exit 1
            build_project || exit 1
            test_project || exit 1
            show_metrics
            log_success "Build and test completed successfully"
            ;;
        build)
            # Only build
            clean_build
            check_syntax || exit 1
            build_project || exit 1
            log_success "Build completed successfully"
            ;;
        test)
            # Only test
            check_syntax || exit 1
            test_project || exit 1
            show_metrics
            log_success "Tests completed successfully"
            ;;
        loop)
            # Continuous loop
            RUN_COUNT=0
            SUCCESS_COUNT=0
            FAILURE_COUNT=0
            
            while [ $RUN_COUNT -lt $MAX_RUNS ]; do
                RUN_COUNT=$((RUN_COUNT + 1))
                log_info "=== Run $RUN_COUNT/$MAX_RUNS ==="
                
                # Check syntax
                if ! check_syntax; then
                    FAILURE_COUNT=$((FAILURE_COUNT + 1))
                    if [ $FAILURE_COUNT -ge 3 ]; then
                        log_error "Too many consecutive failures, exiting"
                        exit 1
                    fi
                    sleep $INTERVAL
                    continue
                fi
                
                # Clean and build
                clean_build
                if ! build_project; then
                    FAILURE_COUNT=$((FAILURE_COUNT + 1))
                    sleep $INTERVAL
                    continue
                fi
                
                # Run tests
                if ! test_project; then
                    FAILURE_COUNT=$((FAILURE_COUNT + 1))
                    sleep $INTERVAL
                    continue
                fi
                
                SUCCESS_COUNT=$((SUCCESS_COUNT + 1))
                FAILURE_COUNT=0
                show_metrics
                
                log_success "Run $RUN_COUNT completed (Success: $SUCCESS_COUNT, Failure: $FAILURE_COUNT)"
                
                # Wait for next iteration
                sleep $INTERVAL
            done
            
            log_success "Completed $RUN_COUNT runs with $SUCCESS_COUNT successes and $FAILURE_COUNT failures"
            ;;
        *)
            echo "Unknown mode: $MODE"
            echo "Usage: $0 [-m mode] [-i interval] [-r max_runs]"
            echo "  -m mode     : loop, once, build, test"
            exit 1
            ;;
    esac
    
    log_success "Auto Build & Test completed"
}

# Handle signals
trap 'log "Received interrupt signal, exiting..."; exit 0' INT TERM

# Start
main "$@"
