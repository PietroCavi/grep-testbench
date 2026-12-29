.PHONY: setup fast-fixed complete-fixed fast-pattern complete-pattern all-tests
SHELL := /bin/bash

setup:
	mkdir -p tests/bin && \
	cd grep && make clean && make -j16 && \
	cd .. && cp grep/src/grep tests/bin/grep && \
	cd grep-gpu && make clean && make -j16 && \
	cd .. && cp grep-gpu/src/grep tests/bin/grep-gpu && \
	rm -f tests/results.log tests/cpu.txt tests/gpu.txt tests/results.csv

fast-fixed: setup
	cd tests && \
	bash fast-fixed.sh | tee -a results.log && \
	rm -f cpu.txt gpu.txt && \
	cd ..

complete-fixed: setup
	cd tests && \
	bash complete-fixed.sh | tee -a results.log && \
	rm -f cpu.txt gpu.txt && \
	cd ..

fast-pattern: setup
	cd tests && \
	bash fast-pattern.sh | tee -a results.log && \
	rm -f cpu.txt gpu.txt && \
	cd ..

complete-pattern: setup
	cd tests && \
	bash complete-pattern.sh | tee -a results.log && \
	rm -f cpu.txt gpu.txt && \
	cd ..

all-tests: setup fast-fixed complete-fixed fast-pattern complete-pattern
	echo "All tests were ran" | tee -a tests/results.log

clean:
	rm -rf tests/bin tests/results.log tests/cpu.txt tests/gpu.txt tests/results.csv
