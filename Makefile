.PHONY: test lint

test:
	./tests/test.sh

lint:
	sh -n cflx herdr-lifecycle-adapter install.sh uninstall.sh tests/test.sh
