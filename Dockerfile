# Rantau+ production image: Go API (public, $PORT) and AI Service
# (internal, 127.0.0.1:8081) in one container. See docs/deploy-render.md.

# --- Go build ---------------------------------------------------------------
FROM golang:1.25-bookworm AS build
WORKDIR /src
COPY backend/go.mod backend/go.sum ./
RUN go mod download
COPY backend/ ./
# timetzdata embeds the zone database: accounts use zones such as Asia/Jakarta
# and the slim runtime image has no /usr/share/zoneinfo.
RUN CGO_ENABLED=0 GOOS=linux go build -tags timetzdata -trimpath -ldflags="-s -w" -o /out/api ./cmd/api \
 && CGO_ENABLED=0 GOOS=linux go build -tags timetzdata -trimpath -ldflags="-s -w" -o /out/migrate ./cmd/migrate

# --- Runtime ----------------------------------------------------------------
FROM node:22-bookworm-slim
ENV NODE_ENV=production
WORKDIR /app

# CA roots for Go TLS clients (SMTP STARTTLS, Google Places).
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=build /out/api /out/migrate /app/bin/

# AI Service has no npm dependencies; only source and corpus are needed.
COPY ai-service/package.json /app/ai-service/package.json
COPY ai-service/src /app/ai-service/src
COPY ai-service/knowledge /app/ai-service/knowledge

COPY deploy/start.sh /app/start.sh
# Strip CR in case the script was checked out with Windows line endings.
RUN sed -i 's/\r$//' /app/start.sh && chmod 0755 /app/start.sh

USER node
EXPOSE 10000
CMD ["/app/start.sh"]
