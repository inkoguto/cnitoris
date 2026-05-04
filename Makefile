CURRENT_VERSION ?= $(shell podman images "lab01:5000/cnitoris" --format '{{.Tag}}' | grep -E '^[0-9]+$$' | sort -rn | head -n 1)
NEW_VERSION ?= $(shell echo $$(( $(if $(CURRENT_VERSION),$(CURRENT_VERSION),0) + 1 )))

build:
	echo $(NEW_VERSION)
	podman build --build-arg BUILDPLATFORM=linux/arm64 --build-arg TARGETPLATFORM=linux/arm64 --build-arg TARGETARCH=arm64 --platform linux/arm64 -t lab01:5000/cnitoris:$(NEW_VERSION) .
push:
	podman push lab01:5000/cnitoris:$(CURRENT_VERSION)
