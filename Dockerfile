
FROM golang:1.26-alpine AS builder

WORKDIR /app

COPY go.mod ./
COPY go.sum ./
COPY cmd/ ./cmd/

RUN CGO_ENABLED=0 GOOS=linux go build -o server ./cmd

FROM alpine:3.22

WORKDIR /app

COPY --from=builder /app/server .

EXPOSE 8070

CMD ["./server"]
