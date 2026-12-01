.DEFAULT_GOAL := bench
JULIA ?= julia
JULIA_FLAGS ?= --project=.
DAY := $(shell printf '%02d' $(N))

.PHONY: setup test bench readme new

setup:
	$(JULIA) $(JULIA_FLAGS) -e 'using Pkg; Pkg.instantiate()'

test:
	$(JULIA) $(JULIA_FLAGS) test/runtests.jl

bench:
	$(JULIA) $(JULIA_FLAGS) bench/update_benchmarks.jl

readme:
	$(JULIA) $(JULIA_FLAGS) bench/update_benchmarks.jl --readme

new:
	@test -n "$(N)" || (echo "usage: make new N=2" && exit 1)
	cp src/dayXY.jl src/day$(DAY).jl
	touch data/day$(DAY)_test.txt data/day$(DAY).txt
	@echo "Created src/day$(DAY).jl and empty data inputs."
