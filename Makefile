TB ?= lsfr_galois_tb
TESTBENCHES := lsfr_galois_tb kogge_stone_tb four_radix_decode_tb ppg_tb wallace_tb multiplier_tb divisor_tb mc_options_accel_tb logic_timing_demo_tb

.PHONY: compile run test clean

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

