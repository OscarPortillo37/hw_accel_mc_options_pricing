#define _POSIX_C_SOURCE 200809L
#include <inttypes.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

/* Replay the actual RTL issue order. Parse and allocate outside timed regions. */
typedef struct { unsigned path, up; } Update;
typedef struct {
    unsigned paths;
    uint64_t spot, strike, up, down, discount, expected_sum, expected_price;
    uint64_t path_cycles, pricing_cycles;
    size_t used;
    Update *updates;
    uint64_t *stocks;
    unsigned *steps;
} Batch;

static void fail(const char *s) { fprintf(stderr, "%s\n", s); exit(1); }
static double now(void) {
    struct timespec t;
    if (clock_gettime(CLOCK_MONOTONIC, &t)) fail("clock_gettime failed");
    return t.tv_sec + t.tv_nsec * 1e-9;
}
static void stamp(const char *label) {
    struct timespec t;
    char date[64];
    clock_gettime(CLOCK_REALTIME, &t);
    struct tm tm;
    gmtime_r(&t.tv_sec, &tm);
    strftime(date, sizeof date, "%Y-%m-%dT%H:%M:%S", &tm);
    printf("%s: %s.%09ldZ\n", label, date, t.tv_nsec);
}
static int compare(const void *a, const void *b) {
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}
int main(int argc, char **argv) {
    if (argc < 2 || argc > 3) fail("Usage: benchmark TRACE [REPETITIONS=100]");
    unsigned reps = 100;
    if (argc == 3) {
        char *end;
        unsigned long n = strtoul(argv[2], &end, 10);
        if (*end || n == 0 || n > 100000) fail("Invalid repetition count");
        reps = (unsigned)n;
    }
    FILE *f = fopen(argv[1], "r");
    if (!f) fail("Cannot open trace; generate it with +CSIM_TRACE first");
    unsigned version, lanes;
    if (fscanf(f, "V %u %u", &version, &lanes) != 2 || version != 1 || !lanes)
        fail("Invalid trace header");
    Batch *batches = NULL, *b = NULL;
    size_t count = 0;
    int open_batch = 0;
    char tag;
    while (fscanf(f, " %c", &tag) == 1) {
        if (tag == 'B') {
            if (open_batch) fail("Missing batch end");
            Batch *next = realloc(batches, (count + 1) * sizeof *batches);
            if (!next) fail("Allocation failed");
            batches = next; b = &batches[count++]; *b = (Batch){0};
            if (fscanf(f, "%u %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64,
                       &b->paths, &b->spot, &b->strike, &b->up, &b->down, &b->discount) != 6
                || !b->paths || b->paths > 65535 || b->spot > INT32_MAX
                || b->strike > INT32_MAX || b->up > INT32_MAX
                || b->down > INT32_MAX || b->discount > INT32_MAX)
                fail("Invalid batch configuration");
            b->updates = calloc((size_t)b->paths * 100, sizeof *b->updates);
            b->stocks = calloc(b->paths, sizeof *b->stocks);
            b->steps = calloc(b->paths, sizeof *b->steps);
            if (!b->updates || !b->stocks || !b->steps) fail("Allocation failed");
            open_batch = 1;
        } else if (tag == 'U') {
            unsigned id, up;
            if (!open_batch || fscanf(f, "%u %u", &id, &up) != 2
                || id >= b->paths || up > 1 || b->used >= (size_t)b->paths * 100)
                fail("Invalid update");
            if (++b->steps[id] > 100) fail("Too many updates for path");
            b->updates[b->used++] = (Update){id, up};
        } else if (tag == 'E') {
            if (!open_batch || fscanf(f, "%" SCNu64 " %" SCNu64 " %" SCNu64 " %" SCNu64,
                &b->expected_sum, &b->expected_price, &b->path_cycles, &b->pricing_cycles) != 4
                || b->used != (size_t)b->paths * 100) fail("Incomplete batch");
            open_batch = 0;
        } else fail("Unknown trace record");
    }
    fclose(f);
    if (!count || open_batch) fail("Incomplete trace");
    uint64_t paths = 0, cycles = 0;
    for (size_t i = 0; i < count; ++i) {
        paths += batches[i].paths;
        cycles += batches[i].path_cycles + batches[i].pricing_cycles;
    }
    printf("Workload: %zu batches, %" PRIu64 " paths, %" PRIu64 " updates, RTL lanes=%u\n",
           count, paths, paths * 100, lanes);
    printf("Matching RTL measured cycles: %" PRIu64 "\n", cycles);
    double *samples = calloc(reps, sizeof *samples);
    if (!samples) fail("Allocation failed");
    stamp("Start");
    double outer_start = now(), total = 0;
    for (unsigned r = 0; r < reps; ++r) {
        double measured = 0;
        for (size_t i = 0; i < count; ++i) {
            b = &batches[i];
            for (unsigned p = 0; p < b->paths; ++p) { b->stocks[p] = b->spot; b->steps[p] = 0; }
            double begin = now();
            uint64_t sum = 0;
            for (size_t j = 0; j < b->used; ++j) {
                Update u = b->updates[j];
                uint64_t stock = b->stocks[u.path] * (u.up ? b->up : b->down) >> 20;
                b->stocks[u.path] = stock;
                if (++b->steps[u.path] == 100 && stock > b->strike) sum += stock - b->strike;
            }
            uint64_t price = ((sum / b->paths) * b->discount) >> 20;
            measured += now() - begin;
            if (sum != b->expected_sum || price != b->expected_price) fail("RTL/C result mismatch");
        }
        samples[r] = measured; total += measured;
    }
    double wall = now() - outer_start;
    stamp("Stop");
    qsort(samples, reps, sizeof *samples, compare);
    printf("Repetitions: %u\n", reps);
    printf("Measured execution per suite: min=%.9f median=%.9f mean=%.9f seconds\n",
           samples[0], (samples[(reps-1)/2] + samples[reps/2])/2, total/reps);
    printf("Measured execution total: %.9f seconds\nBenchmark loop wall time: %.9f seconds\n", total, wall);
    puts("Measured regions include stock updates, payoff accumulation, integer division, and discounting.");
    puts("Exclude trace parsing, allocation, batch initialization, validation, and printing; include timer overhead.");
    puts("Bubble effects are preserved in issue order; CPU does not wait for hardware idle cycles.");
    puts("PASS matched RTL workload");
    for (size_t i = 0; i < count; ++i) {
        free(batches[i].updates); free(batches[i].stocks); free(batches[i].steps);
    }
    free(batches); free(samples);
    return 0;
}
