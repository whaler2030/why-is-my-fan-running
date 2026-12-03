#include "CSystemMetrics.h"
#include <libproc.h>
#include <mach/mach.h>
#include <stddef.h>
#include <string.h>
#include <sys/resource.h>

FCHostReading FCReadHost(void) {
    FCHostReading result = {0};
    mach_port_t host = mach_host_self();
    host_cpu_load_info_data_t cpu = {0};
    mach_msg_type_number_t cpu_count = HOST_CPU_LOAD_INFO_COUNT;
    if (host_statistics(host, HOST_CPU_LOAD_INFO, (host_info_t)&cpu, &cpu_count) == KERN_SUCCESS) {
        result.cpu_valid = true;
        result.user_ticks = cpu.cpu_ticks[CPU_STATE_USER];
        result.system_ticks = cpu.cpu_ticks[CPU_STATE_SYSTEM];
        result.idle_ticks = cpu.cpu_ticks[CPU_STATE_IDLE];
        result.nice_ticks = cpu.cpu_ticks[CPU_STATE_NICE];
    }
    vm_statistics64_data_t vm = {0};
    // Request only the rev1 fields we consume; newer SDK structs may exceed
    // the count supported by an older running kernel.
    mach_msg_type_number_t vm_count = HOST_VM_INFO64_REV1_COUNT;
    vm_size_t page_size = 0;
    if (host_statistics64(host, HOST_VM_INFO64, (host_info64_t)&vm, &vm_count) == KERN_SUCCESS
        && host_page_size(host, &page_size) == KERN_SUCCESS) {
        result.memory_valid = true;
        result.active_pages = vm.active_count;
        result.inactive_pages = vm.inactive_count;
        result.speculative_pages = vm.speculative_count;
        result.wired_pages = vm.wire_count;
        result.compressed_pages = vm.compressor_page_count;
        result.purgeable_pages = vm.purgeable_count;
        result.external_pages = vm.external_page_count;
        result.page_size = page_size;
    }
    mach_port_deallocate(mach_task_self(), host);
    return result;
}

int FCListPIDs(int32_t *buffer, int capacity) {
    return proc_listallpids(buffer, capacity * (int)sizeof(int32_t));
}

bool FCReadProcess(int32_t pid, FCProcessReading *reading) {
    struct rusage_info_v2 info = {0};
    if (proc_pid_rusage(pid, RUSAGE_INFO_V2, (rusage_info_t *)&info) != 0) return false;
    reading->start_time = info.ri_proc_start_abstime;
    reading->cpu_nanoseconds = info.ri_user_time + info.ri_system_time;
    reading->footprint_bytes = info.ri_phys_footprint;
    reading->resident_bytes = info.ri_resident_size;
    return true;
}

void FCReadProcessName(int32_t pid, char *buffer, int capacity) {
    if (capacity <= 0) return;
    buffer[0] = '\0';
    proc_name(pid, buffer, (uint32_t)capacity);
    buffer[capacity - 1] = '\0';
}

void FCReadProcessPath(int32_t pid, char *buffer, int capacity) {
    if (capacity <= 0) return;
    buffer[0] = '\0';
    proc_pidpath(pid, buffer, (uint32_t)capacity);
    buffer[capacity - 1] = '\0';
}
