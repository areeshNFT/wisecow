#!/usr/bin/env python3
"""
System Health Monitoring Script
Monitors CPU, memory, disk space, and running processes
"""

import psutil
import time
import logging
from datetime import datetime
import sys
import os

# Configuration - Thresholds (adjust as needed)
CPU_THRESHOLD = 80          # Percentage
MEMORY_THRESHOLD = 80       # Percentage
DISK_THRESHOLD = 80         # Percentage
PROCESS_THRESHOLD = 150     # Number of processes

# Logging setup
LOG_FILE = "system_health.log"
ALERT_FILE = "system_alerts.log"

# Set up logging
def setup_logging():
    logging.basicConfig(
        level=logging.INFO,
        format='%(asctime)s - %(levelname)s - %(message)s',
        handlers=[
            logging.FileHandler(LOG_FILE),
            logging.StreamHandler(sys.stdout)
        ]
    )
    
    # Separate alert logger
    alert_logger = logging.getLogger('alerts')
    alert_logger.setLevel(logging.WARNING)
    alert_handler = logging.FileHandler(ALERT_FILE)
    alert_handler.setFormatter(logging.Formatter('%(asctime)s - %(levelname)s - %(message)s'))
    alert_logger.addHandler(alert_handler)
    
    return logging.getLogger(), alert_logger

logger, alert_logger = setup_logging()

def check_cpu():
    """Check CPU usage"""
    try:
        cpu_usage = psutil.cpu_percent(interval=1)
        logger.info(f"CPU Usage: {cpu_usage:.1f}%")
        
        if cpu_usage > CPU_THRESHOLD:
            alert_logger.warning(f"High CPU usage: {cpu_usage:.1f}% (Threshold: {CPU_THRESHOLD}%)")
            return False
        elif cpu_usage > (CPU_THRESHOLD - 10):
            alert_logger.warning(f"Warning: CPU usage getting high: {cpu_usage:.1f}%")
            return True
            
        return True
    except Exception as e:
        logger.error(f"CPU check failed: {e}")
        return True

def check_memory():
    """Check Memory usage"""
    try:
        memory = psutil.virtual_memory()
        memory_usage = memory.percent
        total_gb = memory.total / (1024 ** 3)
        used_gb = memory.used / (1024 ** 3)
        
        logger.info(f"Memory Usage: {memory_usage:.1f}% ({used_gb:.1f}GB/{total_gb:.1f}GB)")
        
        if memory_usage > MEMORY_THRESHOLD:
            alert_logger.warning(f"High Memory usage: {memory_usage:.1f}% (Threshold: {MEMORY_THRESHOLD}%)")
            return False
        elif memory_usage > (MEMORY_THRESHOLD - 10):
            alert_logger.warning(f"Warning: Memory usage getting high: {memory_usage:.1f}%")
            return True
            
        return True
    except Exception as e:
        logger.error(f"Memory check failed: {e}")
        return True

def check_disk():
    """Check Disk space"""
    try:
        disk = psutil.disk_usage('/')
        disk_usage = disk.percent
        total_gb = disk.total / (1024 ** 3)
        used_gb = disk.used / (1024 ** 3)
        free_gb = disk.free / (1024 ** 3)
        
        logger.info(f"Disk Usage: {disk_usage:.1f}% ({used_gb:.1f}GB/{total_gb:.1f}GB, free: {free_gb:.1f}GB)")
        
        if disk_usage > DISK_THRESHOLD:
            alert_logger.warning(f"High Disk usage: {disk_usage:.1f}% (Threshold: {DISK_THRESHOLD}%)")
            return False
        elif disk_usage > (DISK_THRESHOLD - 10):
            alert_logger.warning(f"Warning: Disk usage getting high: {disk_usage:.1f}%")
            return True
            
        return True
    except Exception as e:
        logger.error(f"Disk check failed: {e}")
        return True

def check_processes():
    """Check Running processes"""
    try:
        process_count = len(psutil.pids())
        logger.info(f"Running Processes: {process_count}")
        
        if process_count > PROCESS_THRESHOLD:
            alert_logger.warning(f"High number of running processes: {process_count} (Threshold: {PROCESS_THRESHOLD})")
            return False
            
        return True
    except Exception as e:
        logger.error(f"Process check failed: {e}")
        return True

def check_zombies():
    """Check for zombie processes"""
    try:
        zombie_count = 0
        for proc in psutil.process_iter(['status']):
            if proc.info['status'] == psutil.STATUS_ZOMBIE:
                zombie_count += 1
                
        if zombie_count > 0:
            alert_logger.warning(f"Zombie processes detected: {zombie_count}")
            return False
            
        return True
    except Exception as e:
        logger.error(f"Zombie process check failed: {e}")
        return True

def monitor_system():
    """Main monitoring function"""
    logger.info("=== Starting System Health Check ===")
    
    print(f"\n=== System Health Monitoring ===")
    print(f"Timestamp: {datetime.now().strftime('%Y-%m-%d %H:%M:%S')}")
    print(f"Thresholds - CPU: {CPU_THRESHOLD}%, Memory: {MEMORY_THRESHOLD}%, Disk: {DISK_THRESHOLD}%")
    print("-" * 40)
    
    # Run all checks
    cpu_ok = check_cpu()
    memory_ok = check_memory()
    disk_ok = check_disk()
    processes_ok = check_processes()
    zombies_ok = check_zombies()
    
    # Summary
    print(f"\n=== Summary ===")
    if all([cpu_ok, memory_ok, disk_ok, processes_ok, zombies_ok]):
        print("All systems normal ✅")
        logger.info("All systems normal")
    else:
        print("Some issues detected ⚠️ - Check alert logs for details")
        
    logger.info("=== System Health Check Completed ===")
    print(f"\nLog file: {LOG_FILE}")
    print(f"Alert file: {ALERT_FILE}")

def continuous_monitoring(interval=60):
    """Run monitoring continuously"""
    print(f"Running in continuous mode ({interval} second intervals). Press Ctrl+C to stop.")
    try:
        while True:
            monitor_system()
            print(f"\nWaiting {interval} seconds...")
            time.sleep(interval)
    except KeyboardInterrupt:
        print("\nMonitoring stopped by user")

def main():
    """Main function with command line argument handling"""
    if len(sys.argv) > 1:
        if sys.argv[1] in ['-h', '--help']:
            print("""
System Health Monitoring Script
Usage: python system_monitor.py [options]

Options:
  -h, --help      Show this help message
  -c, --continuous  Run continuously every 60 seconds
  -t, --test      Test with custom thresholds (CPU MEMORY DISK PROCESSES)

Example:
  python system_monitor.py --continuous
  python system_monitor.py --test 70 75 80 100
            """)
            return
            
        elif sys.argv[1] in ['-c', '--continuous']:
            continuous_monitoring()
            return
            
        elif sys.argv[1] in ['-t', '--test'] and len(sys.argv) >= 6:
            global CPU_THRESHOLD, MEMORY_THRESHOLD, DISK_THRESHOLD, PROCESS_THRESHOLD
            CPU_THRESHOLD = float(sys.argv[2])
            MEMORY_THRESHOLD = float(sys.argv[3])
            DISK_THRESHOLD = float(sys.argv[4])
            PROCESS_THRESHOLD = int(sys.argv[5])
            print(f"Using custom thresholds: CPU={CPU_THRESHOLD}%, Memory={MEMORY_THRESHOLD}%, Disk={DISK_THRESHOLD}%, Processes={PROCESS_THRESHOLD}")
    
    # Single run
    monitor_system()

if __name__ == "__main__":
    # Check if psutil is installed
    try:
        import psutil
    except ImportError:
        print("Error: psutil library not installed. Install it using:")
        print("pip install psutil")
        sys.exit(1)
    
    main()