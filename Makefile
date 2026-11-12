.PHONY: compile run clean

compile:
	mkdir -p build
	cd build && vcs -full64 -debug_access+all -F ../src/cmd_fl

run:
	cd build && ./simv

clean:
	rm -rf build

