VERSION ?= $(shell v=$$(podman images "lab01:5000/cnitoris" --format '{{.Tag}}' | grep -E '^[0-9]+$$' | sort -rn | head -n 1); echo $$(($${v:-0} + 1)))

build:
	podman build --build-arg BUILDPLATFORM=linux/arm64 --build-arg TARGETPLATFORM=linux/arm64 --build-arg TARGETARCH=arm64 --platform linux/arm64 -t lab01:5000/cnitoris:$(VERSION) .
