VERSION := $(shell tr -d '[:space:]' < VERSION)
PREFIX ?= $(HOME)/.local
BINDIR ?= $(PREFIX)/bin
SHAREDIR ?= $(PREFIX)/share/stardesk-ubuntu

.PHONY: help install uninstall test deb tarball clean

help:
	@echo "Target:"
	@echo "  make install    Install perintah 'stardesk-ubuntu' ke $(BINDIR)"
	@echo "  make uninstall  Hapus perintah yang diinstall make install"
	@echo "  make test       Jalankan smoke test"
	@echo "  make deb        Bangun paket .deb di dist/"
	@echo "  make tarball    Bangun arsip .tar.gz di dist/"

install:
	mkdir -p "$(BINDIR)" "$(SHAREDIR)"
	install -m 0755 stardesk-ubuntu "$(BINDIR)/stardesk-ubuntu"
	install -m 0755 install.sh run.sh doctor.sh uninstall.sh launcher.sh verify.sh clean-uninstall.sh fix-webview2.sh VERSION "$(SHAREDIR)/"
	@echo "Terinstall. Pastikan $(BINDIR) ada di PATH, lalu jalankan: stardesk-ubuntu doctor"

uninstall:
	rm -f "$(BINDIR)/stardesk-ubuntu"
	rm -f "$(SHAREDIR)/install.sh" "$(SHAREDIR)/run.sh" "$(SHAREDIR)/doctor.sh" "$(SHAREDIR)/uninstall.sh" "$(SHAREDIR)/launcher.sh" "$(SHAREDIR)/verify.sh" "$(SHAREDIR)/clean-uninstall.sh" "$(SHAREDIR)/fix-webview2.sh" "$(SHAREDIR)/VERSION"
	@echo "Perintah stardesk-ubuntu dihapus. Data Wine prefix tidak disentuh."

test:
	./tests/smoke.sh

deb:
	./packaging/build-deb.sh

tarball:
	mkdir -p dist
	tar --exclude='./dist' --exclude='./.git' -czf "dist/stardesk-ubuntu-$(VERSION).tar.gz" .
	@echo "Arsip dibuat: dist/stardesk-ubuntu-$(VERSION).tar.gz"

clean:
	rm -rf dist
