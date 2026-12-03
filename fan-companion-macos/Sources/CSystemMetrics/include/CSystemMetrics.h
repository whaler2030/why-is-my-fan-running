#ifndef C_SYSTEM_METRICS_H
#define C_SYSTEM_METRICS_H
#include <stdbool.h>
#include <stdint.h>

typedef struct {
    bool cpu_valid;
    bool memory_valid;
    uint32_t user_ticks, system_ticks, idle_ticks, nice_ticks;
    uint64_t active_pages, inactive_pages, speculative_pages, wired_pages;
    uint64_t compressed_pages, purgeable_pages, external_pages, page_size;
} FCHostReading;

typedef struct {
    uint64_t start_time;
    uint64_t cpu_nanoseconds;
    uint64_t footprint_bytes;
    uint64_t resident_bytes;
} FCProcessReading;

FCHostReading FCReadHost(void);
int FCListPIDs(int32_t *buffer, int capacity);
bool FCReadProcess(int32_t pid, FCProcessReading *reading);
void FCReadProcessName(int32_t pid, char *buffer, int capacity);
void FCReadProcessPath(int32_t pid, char *buffer, int capacity);
#endif
