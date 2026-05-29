FROM node:20-alpine AS web-builder

WORKDIR /src/web

RUN corepack enable && corepack prepare pnpm@9.15.9 --activate

COPY web/package.json web/pnpm-lock.yaml ./

RUN pnpm install --frozen-lockfile

COPY web/ ./
RUN pnpm exec vite build


FROM golang:1.21-alpine AS go-builder

WORKDIR /src

COPY srv/go.mod srv/go.sum ./

RUN go mod download

COPY srv/ ./

# 这里必须在 go build 之前完成，因为 srv/main.go 使用了 //go:embed web/*
COPY --from=web-builder /src/web/dist ./web

# 编译静态 Go 二进制，去掉调试信息以减小镜像体积
RUN CGO_ENABLED=0 GOOS=linux go build -trimpath -ldflags="-s -w" -o /trace-gui_app .


FROM alpine:3.20
ENV TZ=Asia/Shanghai

RUN apk add --no-cache ca-certificates tzdata

COPY --from=go-builder /trace-gui_app /trace-gui_app

WORKDIR /trace-gui

VOLUME ["/trace-gui"]

EXPOSE 80

ENTRYPOINT ["/trace-gui_app"]
