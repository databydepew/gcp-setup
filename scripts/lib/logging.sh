#!/bin/bash

# Logging utilities

# Setup logging
LOG_FILE="${LOG_DIR:-./logs}/cleanup-$(date +%Y%m%d-%H%M%S).log"
mkdir -p "$(dirname "${LOG_FILE}")"

# Color codes (if not already defined)
RED=${RED:-'\033[0;31m'}
GREEN=${GREEN:-'\033[0;32m'}
YELLOW=${YELLOW:-'\033[1;33m'}
BLUE=${BLUE:-'\033[0;34m'}
NC=${NC:-'\033[0m'}

# Log levels
LOG_LEVEL_DEBUG=0
LOG_LEVEL_INFO=1
LOG_LEVEL_WARN=2
LOG_LEVEL_ERROR=3
LOG_LEVEL_SUCCESS=4

CURRENT_LOG_LEVEL=${LOG_LEVEL_INFO}

# Log function
_log() {
    local level=$1
    local level_name=$2
    local color=$3
    shift 3
    local message="$*"
    
    local timestamp
    timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    # Console output with color
    echo -e "${color}[${level_name}]${NC} ${message}"
    
    # File output without color
    echo "[${timestamp}] [${level_name}] ${message}" >> "${LOG_FILE}"
}

log_debug() {
    [[ ${CURRENT_LOG_LEVEL} -le ${LOG_LEVEL_DEBUG} ]] && \
        _log ${LOG_LEVEL_DEBUG} "DEBUG" "${BLUE}" "$@"
}

log_info() {
    [[ ${CURRENT_LOG_LEVEL} -le ${LOG_LEVEL_INFO} ]] && \
        _log ${LOG_LEVEL_INFO} "INFO" "${NC}" "$@"
}

log_warn() {
    [[ ${CURRENT_LOG_LEVEL} -le ${LOG_LEVEL_WARN} ]] && \
        _log ${LOG_LEVEL_WARN} "WARN" "${YELLOW}" "$@"
}

error() {
    _log ${LOG_LEVEL_ERROR} "ERROR" "${RED}" "$@"
}

log_success() {
    _log ${LOG_LEVEL_SUCCESS} "SUCCESS" "${GREEN}" "$@"
}

log_section() {
    local title="$*"
    echo ""
    echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  ${title}${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════════════${NC}"
    echo ""
    echo "" >> "${LOG_FILE}"
    echo "========================================" >> "${LOG_FILE}"
    echo "  ${title}" >> "${LOG_FILE}"
    echo "========================================" >> "${LOG_FILE}"
    echo "" >> "${LOG_FILE}"
}

log_header() {
    local title="$*"
    echo ""
    echo -e "${GREEN}╔═══════════════════════════════════════════════════════╗${NC}"
    echo -e "${GREEN}║                                                       ║${NC}"
    echo -e "${GREEN}║  ${title}${NC}"
    echo -e "${GREEN}║                                                       ║${NC}"
    echo -e "${GREEN}╚═══════════════════════════════════════════════════════╝${NC}"
    echo ""
}

# Export functions
export -f log_debug
export -f log_info
export -f log_warn
export -f error
export -f log_success
export -f log_section
export -f log_header
