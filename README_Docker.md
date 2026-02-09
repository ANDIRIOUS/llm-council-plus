# LLM Council Plus - Docker Deployment

Guia completa para construir y ejecutar LLM Council Plus en Docker.

## Tabla de Contenidos

- [Requisitos Previos](#requisitos-previos)
- [Quick Start](#quick-start)
- [Configuracion de API Keys](#configuracion-de-api-keys)
- [Construccion de la Imagen](#construccion-de-la-imagen)
- [Ejecucion](#ejecucion)
- [Deploy en GCP Cloud Run](#deploy-en-gcp-cloud-run)
- [Arquitectura del Contenedor](#arquitectura-del-contenedor)
- [Configuracion Avanzada](#configuracion-avanzada)
- [Troubleshooting](#troubleshooting)

---

## Requisitos Previos

- **Docker** >= 20.10 (o Docker Desktop)
- **Docker Compose** >= 2.0 (incluido en Docker Desktop)
- Al menos **una API key** de un proveedor LLM (OpenRouter, OpenAI, Anthropic, etc.)

Verificar instalacion:
```bash
docker --version
docker compose version
```

---

## Quick Start

```bash
# 1. Clonar el repositorio
git clone <repo-url>
cd Council

# 2. Crear archivo de configuracion con API keys
cp .env.example .env
# Editar .env con tus API keys (ver seccion siguiente)

# 3. Construir y ejecutar
docker compose up --build

# 4. Abrir en el navegador
# http://localhost:8080
```

Eso es todo. La aplicacion estara disponible en **http://localhost:8080**.

---

## Configuracion de API Keys

### Paso 1: Crear archivo .env

```bash
cp .env.example .env
```

### Paso 2: Agregar tus API keys

Edita el archivo `.env` con tu editor preferido. Solo necesitas configurar los proveedores que quieras usar:

```bash
# Minimo: configura al menos un proveedor
OPENROUTER_API_KEY=sk-or-v1-xxx...

# Opcional: proveedores directos
OPENAI_API_KEY=sk-proj-xxx...
ANTHROPIC_API_KEY=sk-ant-xxx...
GOOGLE_API_KEY=AIzaSy-xxx...
GROQ_API_KEY=gsk_xxx...

# Opcional: busqueda web
TAVILY_API_KEY=tvly-xxx...
```

### Proveedores recomendados para empezar

| Proveedor | Ventaja | Costo |
|-----------|---------|-------|
| **OpenRouter** | Acceso a 100+ modelos con una sola key | Variable (hay modelos gratuitos) |
| **Groq** | Ultra rapido (Llama 3, Mixtral) | Generoso tier gratuito |
| **Google** | Gemini Pro/Flash | Tier gratuito disponible |

---

## Construccion de la Imagen

### Con Docker Compose (recomendado)

```bash
# Construir y ejecutar en un solo comando
docker compose up --build

# Construir sin ejecutar
docker compose build

# Ejecutar en background
docker compose up -d --build
```

### Con Docker directo

```bash
# Construir la imagen
docker build -t council .

# Verificar que se creo
docker images | grep council
```

### Que hace el build (multi-stage)

```
Stage 1: frontend-builder
  - Instala dependencias de Node.js (npm ci)
  - Compila React app (npm run build)
  - Output: archivos estaticos en /dist

Stage 2: backend-builder
  - Instala uv (gestor de paquetes Python)
  - Instala dependencias de Python (uv sync)
  - Output: virtual environment en /.venv

Stage 3: runtime
  - Imagen base: python:3.12-slim
  - Instala nginx + supervisor
  - Copia: .venv + backend + frontend build
  - Configura nginx como reverse proxy
  - Puerto expuesto: 8080
```

---

## Ejecucion

### Con Docker Compose

```bash
# Iniciar
docker compose up -d

# Ver logs en tiempo real
docker compose logs -f

# Detener
docker compose down

# Detener y eliminar datos persistidos
docker compose down -v
```

### Con Docker directo

```bash
# Ejecutar con archivo .env
docker run -d \
  --name council-app \
  -p 8080:8080 \
  --env-file .env \
  -v council-data:/app/data \
  council

# Ver logs
docker logs -f council-app

# Detener
docker stop council-app

# Eliminar
docker rm council-app
```

### Verificar que funciona

```bash
# Health check
curl http://localhost:8080/health

# Deberia responder:
# {"status":"ok","service":"LLM Council API"}

# Verificar frontend
curl -s http://localhost:8080 | head -5
# Deberia devolver HTML
```

### Acceso desde otros dispositivos en la red

El contenedor ya escucha en todas las interfaces. Desde otros dispositivos en la misma red:

```
http://<IP-DE-TU-MAQUINA>:8080
```

---

## Deploy en GCP Cloud Run

### Paso 1: Autenticarse y configurar proyecto

```bash
gcloud auth login
gcloud config set project TU_PROYECTO_GCP
gcloud config set run/region us-central1
```

### Paso 2: Habilitar APIs necesarias

```bash
gcloud services enable \
  run.googleapis.com \
  cloudbuild.googleapis.com \
  artifactregistry.googleapis.com \
  secretmanager.googleapis.com
```

### Paso 3: Subir API keys a Secret Manager

```bash
echo -n "tu-api-key" | gcloud secrets create openrouter-api-key --data-file=-
echo -n "tu-api-key" | gcloud secrets create openai-api-key --data-file=-
echo -n "tu-api-key" | gcloud secrets create anthropic-api-key --data-file=-
# ... repetir para cada key que necesites
```

### Paso 4: Build y push de la imagen

```bash
# Opcion A: Cloud Build (construye en la nube, no necesitas Docker local)
gcloud builds submit --tag gcr.io/TU_PROYECTO/council-app

# Opcion B: Build local + push
docker build -t gcr.io/TU_PROYECTO/council-app .
docker push gcr.io/TU_PROYECTO/council-app
```

### Paso 5: Deploy a Cloud Run

```bash
gcloud run deploy council-app \
  --image gcr.io/TU_PROYECTO/council-app \
  --platform managed \
  --region us-central1 \
  --memory 2Gi \
  --cpu 2 \
  --timeout 900 \
  --min-instances 1 \
  --max-instances 10 \
  --port 8080 \
  --allow-unauthenticated \
  --set-secrets="OPENROUTER_API_KEY=openrouter-api-key:latest" \
  --set-secrets="OPENAI_API_KEY=openai-api-key:latest" \
  --set-secrets="ANTHROPIC_API_KEY=anthropic-api-key:latest"
```

### Paso 6: Verificar

```bash
# Obtener URL del servicio
gcloud run services describe council-app --format="value(status.url)"

# Probar
curl $(gcloud run services describe council-app --format="value(status.url)")/health
```

> Para la configuracion completa de GCP con IAP, dominio personalizado y Firestore,
> ver [docs/GCP_DEPLOYMENT_PROPOSAL.md](docs/GCP_DEPLOYMENT_PROPOSAL.md).

---

## Arquitectura del Contenedor

```
Puerto 8080 (expuesto)
       |
       v
   +---------+
   |  Nginx  |
   +---------+
       |
       +-- /           --> Archivos estaticos React (SPA)
       |                    /usr/share/nginx/html/
       |
       +-- /api/*       --> Reverse proxy a FastAPI
       |                    http://127.0.0.1:8001
       |
       +-- /health      --> Health check del backend
       |
       v
   +----------+
   | Uvicorn  |  (puerto 8001, solo interno)
   +----------+
   | FastAPI  |
   |----------|
   | Council  |  <-- Orquestacion de 3 stages
   | Providers|  <-- OpenAI, Anthropic, Google, etc.
   | Storage  |  <-- /app/data/ (volumen montado)
   +----------+

Gestionado por: supervisord
  - Programa 1: nginx (daemon off)
  - Programa 2: uvicorn (backend)
```

### Archivos de configuracion

| Archivo | Proposito |
|---------|-----------|
| `Dockerfile` | Build multi-stage (frontend + backend + runtime) |
| `docker-compose.yml` | Orquestacion local con volumen persistente |
| `docker/nginx.conf` | Proxy reverso + SPA routing + SSE support |
| `docker/supervisord.conf` | Gestiona nginx + uvicorn en un solo contenedor |
| `docker/entrypoint.sh` | Inicializacion: crea directorios, muestra info |
| `.dockerignore` | Excluye archivos innecesarios del build context |
| `.env.example` | Plantilla de variables de entorno |

---

## Configuracion Avanzada

### Cambiar el puerto

```bash
# Docker Compose: editar docker-compose.yml
ports:
  - "3000:8080"  # Cambiar 8080 por el puerto deseado

# Docker directo
docker run -p 3000:8080 --env-file .env council
```

### Persistencia de datos

Por defecto, Docker Compose crea un volumen `council-data` para persistir:
- `data/settings.json` - Configuracion del council
- `data/conversations/` - Historial de conversaciones

```bash
# Ver volumenes
docker volume ls | grep council

# Backup del volumen
docker run --rm -v council-data:/data -v $(pwd):/backup \
  alpine tar czf /backup/council-backup.tar.gz -C /data .

# Restaurar backup
docker run --rm -v council-data:/data -v $(pwd):/backup \
  alpine tar xzf /backup/council-backup.tar.gz -C /data
```

### Variables de entorno adicionales

Ademas de las API keys, puedes configurar:

```bash
# En tu .env:

# Configurar un endpoint de Ollama externo (no en el contenedor)
# OLLAMA_BASE_URL=http://host.docker.internal:11434
```

### Conectar a Ollama local

Si tienes Ollama corriendo en tu maquina host:

```bash
# Linux
docker run -p 8080:8080 --env-file .env \
  --add-host=host.docker.internal:host-gateway \
  council

# macOS / Windows (Docker Desktop)
# host.docker.internal funciona automaticamente
docker run -p 8080:8080 --env-file .env council

# Luego en la UI: Settings > Ollama URL = http://host.docker.internal:11434
```

### Reconstruir sin cache

```bash
# Si algo falla o quieres empezar limpio
docker compose build --no-cache
docker compose up
```

---

## Troubleshooting

### El build falla en npm ci

```
Error: npm ERR! could not resolve dependency
```

**Solucion**: Asegurate de que `frontend/package-lock.json` existe y esta actualizado:
```bash
cd frontend && npm install && cd ..
docker compose build --no-cache
```

### El build falla en uv sync

```
Error: No solution found for dependencies
```

**Solucion**: Asegurate de que `uv.lock` existe y esta actualizado:
```bash
uv sync
docker compose build --no-cache
```

### El contenedor arranca pero no responde

```bash
# Ver logs detallados
docker compose logs -f

# Verificar que ambos procesos estan corriendo
docker exec council-app supervisorctl status
# Deberia mostrar:
# nginx    RUNNING   pid XX, uptime X:XX:XX
# uvicorn  RUNNING   pid XX, uptime X:XX:XX
```

### Error "Could not connect to Ollama"

Ollama no corre dentro del contenedor. Si quieres usar modelos locales:

1. Asegurate de que Ollama esta corriendo en tu maquina
2. En la UI, ve a Settings > Ollama URL
3. Cambia la URL a `http://host.docker.internal:11434`

### Los cambios no se reflejan

```bash
# Reconstruir la imagen completamente
docker compose down
docker compose build --no-cache
docker compose up
```

### Ver el tamano de la imagen

```bash
docker images council
# La imagen deberia pesar ~500-700 MB
```

---

## Estructura de Archivos Docker

```
Council/
├── Dockerfile               # Build multi-stage
├── docker-compose.yml       # Orquestacion local
├── .dockerignore            # Excluir del build
├── .env.example             # Plantilla de API keys
├── .env                     # Tu configuracion (no se sube a git)
└── docker/
    ├── nginx.conf           # Reverse proxy config
    ├── supervisord.conf     # Process manager config
    └── entrypoint.sh        # Script de inicializacion
```
