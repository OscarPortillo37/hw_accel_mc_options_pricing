TB ?= lsfr_galois_tb
.DEFAULT_GOAL := compile
CSIM_TRACE ?= build/csim_workload.txt
CSIM_REPETITIONS ?= 100
TESTBENCHES := lsfr_galois_tb kogge_stone_tb four_radix_decode_tb ppg_tb wallace_tb multiplier_tb divisor_tb mc_options_accel_tb logic_timing_demo_tb

.PHONY: compile run test clean csim-benchmark

csim-benchmark:
	mkdir -p build/csim
	$(CC) -O2 -Wall -Wextra -std=c11 csim/benchmark.c -o build/csim/benchmark
	python3 csim/time_benchmark.py build/csim/benchmark "$(CSIM_TRACE)" $(CSIM_REPETITIONS) > build/csim/matched_timing.txt
	cat build/csim/matched_timing.txt

compile:
	mkdir -p build
	cd build && vcs -full64 -debug_access+all -F ../src/cmd_fl -top $(TB)

run:
	cd build && ./simv

test:
	@set -e; for tb in $(TESTBENCHES); do \
		$(MAKE) compile TB=$$tb; \
		$(MAKE) run; \
	done

clean:
	rm -rf build

