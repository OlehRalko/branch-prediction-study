#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <windows.h>

#define N 32768
#define THRESHOLD 128
#define MAX_PATTERNS 32

#if defined(__clang__)
#define COMPILER "clang " __clang_version__
#elif defined(__GNUC__)
#define COMPILER "gcc " __VERSION__
#else
#define COMPILER "unknown"
#endif

long long kernel(const int *data, int n, int threshold);

typedef struct {
    char name[32];
    double param;
    int *data;
    double taken_rate;
    long transitions;
    long longest_run;
} Pattern;

static unsigned long long rng_state;
static double ticks_per_second;

static void rng_seed(unsigned long long seed)
{
    rng_state = seed ? seed : 88172645463325252ULL;
}

static unsigned long long rng_next(void)
{
    rng_state ^= rng_state << 13;
    rng_state ^= rng_state >> 7;
    rng_state ^= rng_state << 17;
    return rng_state;
}

static double rng_uniform(void)
{
    return (double)(rng_next() >> 11) * (1.0 / 9007199254740992.0);
}

static int value_for(int taken)
{
    int v = (int)(rng_next() % 128);
    return taken ? THRESHOLD + v : v;
}

static int cmp_int(const void *a, const void *b)
{
    int x = *(const int *)a;
    int y = *(const int *)b;
    return (x > y) - (x < y);
}

static void fill_bernoulli(int *d, double p)
{
    for (int i = 0; i < N; i++) {
        d[i] = value_for(rng_uniform() < p);
    }
}

static void fill_periodic(int *d, const int *seq, int len)
{
    for (int i = 0; i < N; i++) {
        d[i] = value_for(seq[i % len]);
    }
}

static void fill_partial_random(int *d, double fraction)
{
    for (int i = 0; i < N; i++) {
        d[i] = (int)(rng_next() % 256);
    }
    qsort(d, N, sizeof(int), cmp_int);

    int *idx = malloc(N * sizeof(int));
    for (int i = 0; i < N; i++) {
        idx[i] = i;
    }
    int k = (int)(fraction * N + 0.5);
    for (int i = 0; i < k; i++) {
        int j = i + (int)(rng_next() % (unsigned long long)(N - i));
        int t = idx[i];
        idx[i] = idx[j];
        idx[j] = t;
        d[idx[i]] = (int)(rng_next() % 256);
    }
    free(idx);
}

static void compute_stats(Pattern *p)
{
    long taken = 0;
    long transitions = 0;
    long run = 1;
    long longest = 1;
    int prev = p->data[0] >= THRESHOLD;
    taken += prev;
    for (int i = 1; i < N; i++) {
        int t = p->data[i] >= THRESHOLD;
        taken += t;
        if (t != prev) {
            transitions++;
            run = 1;
        } else {
            run++;
            if (run > longest) {
                longest = run;
            }
        }
        prev = t;
    }
    p->taken_rate = (double)taken / N;
    p->transitions = transitions;
    p->longest_run = longest;
}

static Pattern *add_pattern(Pattern *pats, int *np, const char *name, double param, unsigned long long seed)
{
    Pattern *p = &pats[(*np)++];
    strncpy(p->name, name, sizeof(p->name) - 1);
    p->name[sizeof(p->name) - 1] = '\0';
    p->param = param;
    p->data = malloc(N * sizeof(int));
    rng_seed(seed);
    return p;
}

static double measure(const int *data, int reps, long long *checksum)
{
    LARGE_INTEGER start, end;
    long long s = 0;
    QueryPerformanceCounter(&start);
    for (int r = 0; r < reps; r++) {
        s += kernel(data, N, THRESHOLD);
    }
    QueryPerformanceCounter(&end);
    *checksum = s;
    double seconds = (double)(end.QuadPart - start.QuadPart) / ticks_per_second;
    return seconds * 1e9 / ((double)reps * N);
}

int main(int argc, char **argv)
{
    const char *label = argc > 1 ? argv[1] : "unknown";
    const char *out_path = argc > 2 ? argv[2] : "results.csv";
    int runs = argc > 3 ? atoi(argv[3]) : 30;
    int reps = argc > 4 ? atoi(argv[4]) : 1000;
    int core = argc > 5 ? atoi(argv[5]) : 2;

    const char *machine = getenv("COMPUTERNAME");
    if (!machine) {
        machine = "unknown";
    }

    LARGE_INTEGER freq;
    QueryPerformanceFrequency(&freq);
    ticks_per_second = (double)freq.QuadPart;

    DWORD cpu_count = GetActiveProcessorCount(ALL_PROCESSOR_GROUPS);
    if (core < 0 || (DWORD)core >= cpu_count || core >= 64) {
        core = 0;
    }
    SetThreadAffinityMask(GetCurrentThread(), (DWORD_PTR)1 << core);
    SetPriorityClass(GetCurrentProcess(), HIGH_PRIORITY_CLASS);

    Pattern pats[MAX_PATTERNS];
    int np = 0;

    double probs[] = {0.0, 0.1, 0.25, 0.5, 0.75, 0.9, 1.0};
    for (int k = 0; k < (int)(sizeof(probs) / sizeof(probs[0])); k++) {
        Pattern *p = add_pattern(pats, &np, "bernoulli", probs[k], 1000 + k);
        fill_bernoulli(p->data, probs[k]);
    }

    int alt[] = {1, 0};
    Pattern *pa = add_pattern(pats, &np, "alternating", 0.5, 2000);
    fill_periodic(pa->data, alt, 2);

    int per4[] = {1, 1, 1, 0};
    Pattern *pp = add_pattern(pats, &np, "period4", 0.75, 2001);
    fill_periodic(pp->data, per4, 4);

    double fractions[] = {0.0, 0.1, 0.25, 0.5, 1.0};
    for (int k = 0; k < (int)(sizeof(fractions) / sizeof(fractions[0])); k++) {
        Pattern *p = add_pattern(pats, &np, "partial_random", fractions[k], 3000 + k);
        fill_partial_random(p->data, fractions[k]);
    }

    for (int i = 0; i < np; i++) {
        compute_stats(&pats[i]);
    }

    FILE *f = fopen(out_path, "a");
    if (!f) {
        fprintf(stderr, "Cannot open %s\n", out_path);
        return 1;
    }
    fseek(f, 0, SEEK_END);
    if (ftell(f) == 0) {
        fprintf(f, "machine,config,compiler,core,pattern,param,taken_rate,transitions,longest_run,run,ns_per_element,checksum\n");
    }

    long long checksum;
    for (int i = 0; i < np; i++) {
        measure(pats[i].data, reps / 10 + 1, &checksum);
    }

    for (int run = 1; run <= runs; run++) {
        for (int i = 0; i < np; i++) {
            double ns = measure(pats[i].data, reps, &checksum);
            fprintf(f, "%s,%s,\"%s\",%d,%s,%.2f,%.4f,%ld,%ld,%d,%.4f,%lld\n",
                    machine, label, COMPILER, core, pats[i].name, pats[i].param,
                    pats[i].taken_rate, pats[i].transitions, pats[i].longest_run,
                    run, ns, checksum);
        }
        printf("\r%s: run %d/%d", label, run, runs);
        fflush(stdout);
    }
    printf("\n");

    fclose(f);
    for (int i = 0; i < np; i++) {
        free(pats[i].data);
    }
    return 0;
}
