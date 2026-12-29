# syntax=docker/dockerfile:1

# Cross-compile on the builder's native architecture (no emulation needed).
FROM --platform=$BUILDPLATFORM golang:1.27.0-alpine@sha256:4c9fe60190a2a3350ddc51de80d0224b8a6698d12bdfc999fee45ea9d6c46dbc AS build
WORKDIR /src
RUN apk add --no-cache ca-certificates
COPY go.mod go.sum ./
RUN --mount=type=cache,target=/go/pkg/mod go mod download
COPY . .
ARG TARGETOS
ARG TARGETARCH
ARG TARGETVARIANT
ARG VCS_REF=dev
ARG BUILD_DATE=unknown
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS=${TARGETOS:-linux} GOARCH=${TARGETARCH:-amd64} \
    GOARM=${TARGETVARIANT#v} \
    go build -trimpath -buildvcs=false \
      -ldflags="-s -w -X main.commit=${VCS_REF} -X main.date=${BUILD_DATE}" \
      -o /out/speedtest-go .

# Static binary, TLS trust roots, no shell or package manager, non-root by default.
FROM scratch
LABEL org.opencontainers.image.title="speedtest-go-container"  \
      org.opencontainers.image.description="Multi-platform speedtest-go CLI container"  \
      org.opencontainers.image.source="https://github.com/lowercase78/speedtest-go-container"  \
      org.opencontainers.image.licenses="MIT"
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build /out/speedtest-go /usr/local/bin/speedtest-go
COPY LICENSE /usr/share/licenses/speedtest-go/LICENSE
USER 65532:65532
WORKDIR /tmp
ENTRYPOINT ["/usr/local/bin/speedtest-go"]
