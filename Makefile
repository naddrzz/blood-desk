BLOOD ?= blood

.PHONY: host deb
host:
	mkdir -p dist
	cd host && $(BLOOD) check && $(BLOOD) test && $(BLOOD) lint && $(BLOOD) build -o ../dist/blood-desk-host

deb: STAGE := $(shell mktemp -d)
deb: host
	test -n "$(STAGE)"
	install -Dm755 dist/blood-desk-host "$(STAGE)/usr/bin/blood-desk-host"
	install -Dm644 deploy/blood-desk.service "$(STAGE)/usr/lib/systemd/system/blood-desk.service"
	install -Dm644 deploy/sshd_config "$(STAGE)/etc/blood-desk/sshd_config"
	install -Dm644 README.md "$(STAGE)/usr/share/doc/blood-desk-host/README.md"
	install -Dm644 deploy/control "$(STAGE)/DEBIAN/control"
	install -Dm644 deploy/conffiles "$(STAGE)/DEBIAN/conffiles"
	dpkg-deb --root-owner-group --build "$(STAGE)" dist/blood-desk-host_0.1.0_amd64.deb
