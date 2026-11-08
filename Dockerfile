FROM golang:1.27.3-alpine3.24@sha256:b8c9b82affbbb82a020bbcf998dad2ba9516944ac7e883524642a481a9505e9c AS builder

ARG VERSION=dev

WORKDIR /app

COPY go.mod go.sum ./

RUN go mod download

COPY cmd ./cmd
COPY internal ./internal

RUN --mount=type=cache,target=/root/.cache/go-build \
    --mount=type=cache,target=/go/pkg/mod \
    CGO_ENABLED=0 GOOS=linux go build -ldflags "-s -w -X main.version=$VERSION" -o http-auth ./cmd/http_auth.go

FROM alpine:3.24.4@sha256:f59abe656b692d901e184be3445e084786602108599d2a51d229c0f5a48c71bf

# zlib is upgraded explicitly because 3.24.4 still ships 1.3.2-r1 (CVE-2026-4738).
RUN apk upgrade --no-cache zlib && apk add --no-cache curl

ARG TS_HTTP_AUTH_BUILD_SHA="dev"
ARG TS_HTTP_AUTH_BUILD_BRANCH="unknown"
ARG TS_HTTP_AUTH_BUILD_COMMIT_DATE="unknown"
ENV TS_HTTP_AUTH_BUILD_SHA=$TS_HTTP_AUTH_BUILD_SHA
ENV TS_HTTP_AUTH_BUILD_BRANCH=$TS_HTTP_AUTH_BUILD_BRANCH
ENV TS_HTTP_AUTH_BUILD_COMMIT_DATE=$TS_HTTP_AUTH_BUILD_COMMIT_DATE

RUN adduser -D -u 1000 app

WORKDIR /app

COPY --from=builder /app/http-auth /app/http-auth

USER app

EXPOSE 12999

ENTRYPOINT ["/app/http-auth"]
