#!/bin/bash

# System Health Monitoring Script for Windows/Git Bash
# Checks CPU, memory, disk space, and running processes

# Configuration - Thresholds (adjust as needed)
CPU_THRESHOLD=80          # Percentage
MEMORY_THRESHOLD=80       # Percentage
DISK_THRESHOLD=80         # Percentage
PROCESS_THRESHOLD=100     # Number of processes

# Log file (using home directory to avoid permission issues)
LOG_FILE="$HOME/system_health.log"
ALERT_FILE="$HOME/system_alerts.log"

# Colors for output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

# Timestamp function
timestamp() {
    echo "$(date '+%Y-%m-%d %H:%M:%S')"
}

# Log function
log_message() {
    echo "$(timestamp) - $1" | tee -a "$LOG_FILE"
}

# Alert function
send_alert() {
    local message="$1"
    local severity="$2"
    
    echo "$(timestamp) - [$severity] $message" | tee -a "$ALERT_FILE" >&2
}

# Windows-compatible CPU usage check
check_cpu() {
    if command -v wmic &> /dev/null; then
        local cpu_usage=$(wmic cpu get loadpercentage | awk 'NR==2 {print $1}')
        log_message "CPU Usage: ${cpu_usage}%"
        
        if [ ! -z "$cpu_usage" ] && [ "$cpu_usage" -gt "$CPU_THRESHOLD" ]; then
            send_alert "High CPU usage: ${cpu_usage}% (Threshold: ${CPU_THRESHOLD}%)" "CRITICAL"
            return 1
        elif [ ! -z "$cpu_usage" ] && [ "$cpu_usage" -gt "$((CPU_THRESHOLD - 10))" ]; then
            send_alert "Warning: CPU usage getting high: ${cpu_usage}%" "WARNING"
            return 2
        fi
    else
        log_message "CPU check not available (wmic not found)"
        return 0
    fi
    
    return 0
}

# Windows-compatible Memory usage check
check_memory() {
    if command -v wmic &> /dev/null; then
        local memory_info=$(wmic OS get FreePhysicalMemory,TotalVisibleMemorySize /Value)
        local free_mem=$(echo "$memory_info" | grep FreePhysicalMemory | cut -d= -f2)
        local total_mem=$(echo "$memory_info" | grep TotalVisibleMemorySize | cut -d= -f2)
        
        if [ ! -z "$free_mem" ] && [ ! -z "$total_mem" ]; then
            local used_mem=$((total_mem - free_mem))
            local memory_usage=$((used_mem * 100 / total_mem))
            
            log_message "Memory Usage: ${memory_usage}% (${used_mem}KB/${total_mem}KB)"
            
            if [ "$memory_usage" -gt "$MEMORY_THRESHOLD" ]; then
                send_alert "High Memory usage: ${memory_usage}% (Threshold: ${MEMORY_THRESHOLD}%)" "CRITICAL"
                return 1
            elif [ "$memory_usage" -gt "$((MEMORY_THRESHOLD - 10))" ]; then
                send_alert "Warning: Memory usage getting high: ${memory_usage}%" "WARNING"
                return 2
            fi
        else
            log_message "Memory check failed - could not retrieve memory info"
        fi
    else
        log_message "Memory check not available (wmic not found)"
        return 0
    fi
    
    return 0
}

# Windows-compatible Disk space check
check_disk() {
    if command -v wmic &> /dev/null; then
        # Get C: drive usage
        local disk_info=$(wmic logicaldisk where "DeviceID='C:'" get Size,FreeSpace /Value)
        local free_space=$(echo "$disk_info" | grep FreeSpace | cut -d= -f2)
        local total_size=$(echo "$disk_info" | grep Size | cut -d= -f2)
        
        if [ ! -z "$free_space" ] && [ ! -z "$total_size" ]; then
            local used_space=$((total_size - free_space))
            local disk_usage=$((used_space * 100 / total_size))
            
            # Convert bytes to GB for readability
            local free_gb=$((free_space / 1024 / 1024 / 1024))
            local total_gb=$((total_size / 1024 / 1024 / 1024))
            local used_gb=$((used_space / 1024 / 1024 / 1024))
            
            log_message "Disk Usage (C:): ${disk_usage}% (${used_gb}GB/${total_gb}GB free: ${free_gb}GB)"
            
            if [ "$disk_usage" -gt "$DISK_THRESHOLD" ]; then
                send_alert "High Disk usage: ${disk_usage}% (Threshold: ${DISK_THRESHOLD}%)" "CRITICAL"
                return 1
            elif [ "$disk_usage" -gt "$((DISK_THRESHOLD - 10))" ]; then
                send_alert "Warning: Disk usage getting high: ${disk_usage}%" "WARNING"
                return 2
            fi
        else
            log_message "Disk check failed - could not retrieve disk info"
        fi
    else
        log_message "Disk check not available (wmic not found)"
        return 0
    fi
    
    return 0
}

# Process count check (Windows compatible)
check_processes() {
    if command -v tasklist &> /dev/null; then
        local process_count=$(tasklist | find /c /v "")
        # Subtract 3 for header lines
        process_count=$((process_count - 3))
        
        log_message "Running Processes: ${process_count}"
        
        if [ "$process_count" -gt "$PROCESS_THRESHOLD" ]; then
            send_alert "High number of running processes: ${process_count} (Threshold: ${PROCESS_THRESHOLD})" "CRITICAL"
            return 1
        fi
    else
        log_message "Process check not available (tasklist not found)"
        return 0
    fi
    
    return 0
}

# Main monitoring function
monitor_system() {
    log_message "=== Starting System Health Check ==="
    
    echo -e "\n${GREEN}=== System Health Monitoring ===${NC}"
    echo -e "Timestamp: $(timestamp)"
    echo -e "Thresholds - CPU: ${CPU_THRESHOLD}%, Memory: ${MEMORY_THRESHOLD}%, Disk: ${DISK_THRESHOLD}%"
    echo -e "----------------------------------------"
    
    # Run all checks
    check_cpu
    cpu_status=$?
    
    check_memory
    memory_status=$?
    
    check_disk
    disk_status=$?
    
    check_processes
    process_status=$?
    
    # Summary
    echo -e "\n${GREEN}=== Summary ===${NC}"
    if [ $cpu_status -eq 0 ] && [ $memory_status -eq 0 ] && [ $disk_status -eq 0 ] && [ $process_status -eq 0 ]; then
        echo -e "${GREEN}All systems normal${NC}"
        log_message "All systems normal"
    else
        echo -e "${YELLOW}Some issues detected. Check alert logs for details.${NC}"
    fi
    
    log_message "=== System Health Check Completed ==="
    echo -e "\nLog file: $LOG_FILE"
    echo -e "Alert file: $ALERT_FILE"
}

# Help function
show_help() {
    echo "System Health Monitoring Script (Windows)"
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -h, --help     Show this help message"
    echo "  -c, --continuous  Run continuously every 60 seconds"
    echo "  -t, --test     Test with custom thresholds (CPU MEMORY DISK PROCESSES)"
    echo ""
    echo "Example:"
    echo "  $0 --continuous"
    echo "  $0 --test 70 75 80 100"
}

# Parse command line arguments
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    show_help
    exit 0
elif [ "$1" = "-c" ] || [ "$1" = "--continuous" ]; then
    echo "Running in continuous mode (60 second intervals). Press Ctrl+C to stop."
    while true; do
        monitor_system
        echo -e "\nWaiting 60 seconds..."
        sleep 60
    done
elif [ "$1" = "-t" ] || [ "$1" = "--test" ]; then
    if [ $# -ge 5 ]; then
        CPU_THRESHOLD=$2
        MEMORY_THRESHOLD=$3
        DISK_THRESHOLD=$4
        PROCESS_THRESHOLD=$5
        echo "Using custom thresholds: CPU=$CPU_THRESHOLD%, Memory=$MEMORY_THRESHOLD%, Disk=$DISK_THRESHOLD%, Processes=$PROCESS_THRESHOLD"
    fi
    monitor_system
else
    monitor_system
fi