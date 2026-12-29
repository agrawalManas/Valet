
# ==========================================
# Stage 1: Build the Go application
# ==========================================
FROM golang:1.27.0-alpine AS builder

WORKDIR /app

# Copy dependency files first for better layer caching
COPY go.mod go.sum ./

# Download dependencies
RUN go mod download

# Copy application source code
COPY . .

# Build the application
RUN CGO_ENABLED=0 GOOS=linux go build \
    -trimpath \
    -ldflags="-s -w" \
    -o /server ./cmd


# ==========================================
# Stage 2: Production runtime
# ==========================================
FROM alpine:3.23

# Install CA certificates and timezone data
RUN apk --no-cache add ca-certificates tzdata

WORKDIR /app

# Create a non-root user
RUN adduser -D -H appuser

# Copy compiled binary from builder
COPY --from=builder /server ./server

# Run as non-root user
USER appuser

# Cloud Run provides the PORT environment variable
EXPOSE 8080

# Start the application
CMD ["./server"]
