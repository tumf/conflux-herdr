.PHONY: test lint

test:
	./tests/test.sh

lint:
	sh -n cflx install.sh uninstall.sh tests/test.sh
