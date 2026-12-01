FROM golang:1.27.4-alpine AS build
WORKDIR /src
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 go build -trimpath -o /bin/pillara-api ./cmd/api

FROM alpine:3.23
COPY --from=build /bin/pillara-api /usr/local/bin/pillara-api
COPY certs/supabase-prod-ca-2021.crt /etc/ssl/pillara/supabase-prod-ca-2021.crt
USER 65532:65532
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/pillara-api"]
