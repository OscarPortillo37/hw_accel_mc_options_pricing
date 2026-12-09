// One random bit per accepted update, in group / time step / lane order.
#include <stdint.h>
#include <stdio.h>
#include <inttypes.h>
#include <math.h>

static int generate(unsigned spot, unsigned strike, const char *payoff_file,
                    const char *step_file, const char *final_file) {
    FILE *paths = fopen(payoff_file,"w"), *steps = fopen(step_file,"w");
    FILE *final = fopen(final_file,"w");
    if (!paths || !steps || !final) return 1;
    const double scale = 1048576, a = 0.2*sqrt(0.01), growth = exp(0.05*0.01);
    double factors[2] = {growth*exp(-a)/cosh(a), growth*exp(a)/cosh(a)};
    uint32_t rng = 0xace1248b;
    uint64_t sum = 0;
    double sum_double = 0;
    for (int group=0; group<6000; group++) {
        uint64_t stock[5];
        double exact[5];
        for (int lane=0; lane<5; lane++) {
            stock[lane] = (uint64_t)(spot*scale);
            exact[lane] = spot;
        }
        for (int step=0; step<100; step++) {
            for (int lane=0; lane<5; lane++) {
                unsigned up = rng >> 31;
                rng = (rng<<1) ^ (up ? UINT32_C(0x46000001) : 0);
                stock[lane] = stock[lane]*(uint64_t)llround(factors[up]*scale) >> 20;
                exact[lane] *= factors[up];
                if (!group) fprintf(steps,"%08" PRIx64 "\n",stock[lane]);
            }
        }
        for (int lane=0; lane<5; lane++) {
            uint64_t k = (uint64_t)(strike*scale);
            uint64_t payoff = stock[lane] > k ? stock[lane]-k : 0;
            fprintf(paths,"%08" PRIx64 "\n",payoff);
            sum += payoff;
            sum_double += fmax(0.0,exact[lane]-strike);
        }
    }
    uint64_t mean = sum/30000, price = mean*(uint64_t)llround(exp(-0.05)*scale) >> 20;
    fprintf(final,"%08" PRIx64 "\n%08" PRIx64 "\n",mean,price);
    printf("spot=%u strike=%u fixed=%.9f same_path_double=%.9f\n",
           spot,strike,price/scale,exp(-0.05)*sum_double/30000);
    fclose(final); fclose(paths); fclose(steps);
    return 0;
}

int main(void) {
    return generate(100,100,"results/payoffs.hex","results/steps.hex","results/final.hex")
        || generate(120,110,"results/payoffs2.hex","results/steps2.hex","results/final2.hex");
}
