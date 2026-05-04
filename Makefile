VERSION ?= $(shell git rev-parse --short HEAD 2>/dev/null || echo "latest")

build:
	docker build --build-arg BUILDPLATFORM=linux/arm64 --build-arg TARGETPLATFORM=linux/arm64 --build-arg TARGETARCH=arm64 --platform linux/arm64 -t lab01:5000/cnitoris:$(VERSION)
