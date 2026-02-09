# ============================================================
# LLM Council Plus - Multi-stage Docker Build
# ============================================================
# Produces a single container running:
#   - Nginx (port 8080)  → serves React SPA + reverse proxies /api
#   - Uvicorn (port 8001) → FastAPI backend (internal only)
#
# Build:  docker build -t council .
# Run:    docker run -p 8080:8080 --env-file .env council
# ============================================================

# ============================================================
# Stage 1: Build Frontend
# ============================================================
FROM node:20-alpine AS frontend-builder

WORKDIR /build/frontend

# Install dependencies first (layer cache optimization)
COPY frontend/package.json frontend/package-lock.json ./
RUN npm ci --no-audit --no-fund

# Copy source and build
COPY frontend/ ./

# Set API URL to empty so the frontend uses relative paths via nginx proxy
ENV VITE_API_URL=""
RUN npm run build


# ============================================================
# Stage 2: Install Backend Dependencies
# ============================================================
FROM python:3.12-slim AS backend-builder

WORKDIR /build

# Install uv (fast Python package manager)
RUN pip install --no-cache-dir uv

# Copy dependency files
COPY pyproject.toml uv.lock ./

# Install dependencies into a virtual environment
RUN uv sync --frozen --no-dev --no-editable


# ============================================================
# Stage 3: Production Runtime
# ============================================================
FROM python:3.12-slim AS runtime

# Install nginx and supervisor
RUN apt-get update && \
    apt-get install -y --no-install-recommends nginx supervisor && \
    rm -rf /var/lib/apt/lists/* && \
    # Remove default nginx site
    rm -f /etc/nginx/sites-enabled/default

WORKDIR /app

# Copy Python virtual environment from builder
COPY --from=backend-builder /build/.venv /app/.venv

# Copy backend source code
COPY backend/ /app/backend/

# Copy built frontend into nginx html directory
COPY --from=frontend-builder /build/frontend/dist /usr/share/nginx/html

# Copy Docker configuration files
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf
COPY docker/entrypoint.sh /app/entrypoint.sh

# Create data directory for local persistence
RUN mkdir -p /app/data/conversations && \
    chmod +x /app/entrypoint.sh

# Add virtual environment to PATH
ENV PATH="/app/.venv/bin:$PATH"
# Ensure Python can find the backend module
ENV PYTHONPATH="/app"
# Disable Python output buffering (important for Docker logs)
ENV PYTHONUNBUFFERED=1

# Cloud Run expects port 8080
EXPOSE 8080

# Health check: verify both nginx and the backend are responding
HEALTHCHECK --interval=30s --timeout=10s --start-period=15s --retries=3 \
    CMD python -c "import urllib.request; urllib.request.urlopen('http://localhost:8080/health')" || exit 1

ENTRYPOINT ["/app/entrypoint.sh"]
