# syntax=docker/dockerfile:1

# Builds the livekit-sip binary from the build context against the GStreamer
# shipped in BASE (/opt/gst-1.28), then copies it over BASE's binary.
# The build context is the livekit-sip checkout.

ARG BASE=lasuite/livekit-sip:1.0.1-sip-video-gst
ARG GOVERSION=1.25

FROM golang:${GOVERSION} AS go-toolchain

FROM ${BASE} AS builder

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8

COPY --from=go-toolchain /usr/local/go /usr/local/go
ENV PATH=/usr/local/go/bin:/go/bin:$PATH
ENV GOPATH=/go

RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential pkg-config ca-certificates binutils \
    libopus-dev libopusfile-dev libsoxr-dev zlib1g-dev libunwind-dev \
    && rm -rf /var/lib/apt/lists/*

ENV PKG_CONFIG_PATH=/opt/gst-1.28/lib/pkgconfig
ENV CGO_LDFLAGS="-Wl,-rpath,/opt/gst-1.28/lib"

WORKDIR /workspace

COPY go.mod .
COPY go.sum .
RUN --mount=type=cache,target=/go/pkg/mod go mod download

COPY res/ res/
COPY cmd/ cmd/
COPY pkg/ pkg/
COPY version/ version/

RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=1 GOOS=linux GOARCH=amd64 \
    go build -trimpath -ldflags='-s -w' -o /out/livekit-sip ./cmd/livekit-sip

RUN readelf -d /out/livekit-sip | grep -E "R(UN)?PATH.*\[/opt/gst-1\.28/lib\]"

FROM ${BASE}

COPY --from=builder /out/livekit-sip /bin/livekit-sip
