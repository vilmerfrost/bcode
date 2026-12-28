.PHONY: build verify
build:
	blood build --release -o ./bcode

verify:
	blood check
	blood lint
	blood test
	blood build --release -o ./bcode
	./bcode torture-check --all
	@BCODE_OFF=1 ./bcode torture-check --all; test $$? -eq 78
	bsynth scan --repo . --json
