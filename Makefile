.DEFAULT_GOAL := bench
JULIA ?= julia
JULIA_FLAGS ?= --startup-file=no --project=.
DAY := $(shell printf '%02d' $(N))
BENCH_FLAGS := $(if $(FORCE),--force)

.PHONY: setup test bench readme new ai

setup:
	$(JULIA) $(JULIA_FLAGS) -e 'using Pkg; Pkg.instantiate()'

test:
	$(JULIA) $(JULIA_FLAGS) test/runtests.jl

bench:
	$(JULIA) $(JULIA_FLAGS) bench/update_benchmarks.jl $(BENCH_FLAGS)

readme:
	$(JULIA) $(JULIA_FLAGS) bench/update_benchmarks.jl --readme

new:
	@test -n "$(N)" || (echo "usage: make new N=2" && exit 1)
	cp src/dayXY.jl src/day$(DAY).jl
	perl -pi -e 's/dayXY/day$(DAY)/g; s/^# Template for [^\n]*\n//' src/day$(DAY).jl
	touch data/day$(DAY)_test.txt data/day$(DAY).txt
	@echo "Created src/day$(DAY).jl and empty data inputs."

ai:
	@test -n "$(N)" || (echo "usage: make ai N=1" && exit 1)
	cp ai/dayXY.jl ai/day$(DAY).jl
	perl -pi -e 's/dayXY/day$(DAY)/g; s/^# Template for [^\n]*\n//' ai/day$(DAY).jl
	@for f in data/day$(DAY).txt data/day$(DAY)_test.txt; do test -e "$$f" || touch "$$f"; done
	@echo "Created ai/day$(DAY).jl."
