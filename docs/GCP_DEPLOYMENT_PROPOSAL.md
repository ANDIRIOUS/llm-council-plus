# LLM Council Plus - Propuesta de Despliegue en GCP

## Tabla de Contenidos

1. [Qué Hace Este Sistema](#qué-hace-este-sistema)
2. [Arquitectura Actual](#arquitectura-actual)
3. [Propuesta de Arquitectura GCP](#propuesta-de-arquitectura-gcp)
4. [Componentes GCP Requeridos](#componentes-gcp-requeridos)
5. [Flujo de Autenticación](#flujo-de-autenticación)
6. [Gestión de API Keys](#gestión-de-api-keys)
7. [Implementación Paso a Paso](#implementación-paso-a-paso)
8. [Estimación de Costos](#estimación-de-costos)
9. [Seguridad y Compliance](#seguridad-y-compliance)

---

## Qué Hace Este Sistema

### Resumen Ejecutivo

**LLM Council Plus** es un sistema de deliberación de IA que orquesta múltiples modelos de lenguaje (LLMs) para responder preguntas complejas. En lugar de depender de un solo modelo, crea un "consejo" de modelos diversos que:

1. **Responden individualmente** (Stage 1)
2. **Se evalúan anónimamente entre sí** (Stage 2)
3. **Un modelo "Chairman" sintetiza la mejor respuesta** (Stage 3)

### El Problema que Resuelve

| Problema | Solución del Council |
|----------|---------------------|
| Sesgos de un solo modelo | Múltiples perspectivas de diferentes proveedores |
| Respuestas inconsistentes | Peer review anónimo elimina favoritismos |
| Información desactualizada | Integración con búsqueda web en tiempo real |
| Dependencia de un proveedor | Soporte híbrido (OpenAI, Anthropic, Google, Ollama, etc.) |
| Falta de transparencia | Todas las respuestas individuales son inspeccionables |

### Flujo de Deliberación Completo

```
┌─────────────────────────────────────────────────────────────────────┐
│                        USUARIO HACE PREGUNTA                         │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                    [OPCIONAL] BÚSQUEDA WEB                           │
│  • DuckDuckGo / Tavily / Brave                                       │
│  • Jina Reader extrae contenido completo                             │
│  • Contexto actualizado para el consejo                              │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        STAGE 1: RESPUESTAS                           │
│                                                                      │
│   ┌─────────┐   ┌─────────┐   ┌─────────┐   ┌─────────┐             │
│   │ Claude  │   │  GPT-4  │   │ Gemini  │   │ Llama   │             │
│   │Sonnet   │   │    o    │   │  Pro    │   │  3.1    │             │
│   └────┬────┘   └────┬────┘   └────┬────┘   └────┬────┘             │
│        │             │             │             │                   │
│        ▼             ▼             ▼             ▼                   │
│   [Respuesta]   [Respuesta]   [Respuesta]   [Respuesta]             │
│                                                                      │
│   • Streaming en tiempo real                                         │
│   • Progreso: "X/Y completados"                                      │
│   • Errores no bloquean otros modelos                                │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                        STAGE 2: PEER REVIEW                          │
│                                                                      │
│   Las respuestas se anonimizan:                                      │
│   "Response A", "Response B", "Response C", "Response D"             │
│                                                                      │
│   Cada modelo RANKEA las respuestas de los demás:                    │
│                                                                      │
│   ┌─────────────────────────────────────────────────────────────┐   │
│   │ MODELO EVALUADOR: Claude Sonnet                              │   │
│   │                                                              │   │
│   │ FINAL RANKING:                                               │   │
│   │ 1. Response C (más precisa y completa)                       │   │
│   │ 2. Response A (buena pero incompleta)                        │   │
│   │ 3. Response D (correcta pero superficial)                    │   │
│   │ 4. Response B (contiene errores menores)                     │   │
│   └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
│   Se calculan rankings agregados (promedio de posiciones)            │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                     STAGE 3: SÍNTESIS FINAL                          │
│                                                                      │
│   El modelo "Chairman" (designado) recibe:                           │
│   • Pregunta original                                                │
│   • Todas las respuestas individuales                                │
│   • Todos los rankings y evaluaciones                                │
│   • Contexto de búsqueda web (si aplica)                             │
│                                                                      │
│   ┌─────────────────────────────────────────────────────────────┐   │
│   │ CHAIRMAN: GPT-4o                                             │   │
│   │                                                              │   │
│   │ Sintetiza la "sabiduría colectiva" en una respuesta          │   │
│   │ comprensiva que incorpora lo mejor de cada perspectiva       │   │
│   └─────────────────────────────────────────────────────────────┘   │
│                                                                      │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                      RESPUESTA FINAL AL USUARIO                      │
│                                                                      │
│   • Vista de tabs para inspeccionar cada respuesta individual        │
│   • Rankings visibles con de-anonimización                           │
│   • Respuesta sintetizada del Chairman                               │
│   • Conversación guardada para historial                             │
└─────────────────────────────────────────────────────────────────────┘
```

### Modos de Ejecución

El sistema ofrece 3 niveles de deliberación:

| Modo | Stages | Caso de Uso |
|------|--------|-------------|
| **Chat Only** | Solo Stage 1 | Respuestas rápidas, comparar modelos |
| **Chat + Ranking** | Stages 1 & 2 | Ver evaluación sin síntesis |
| **Full Deliberation** | Stages 1, 2 & 3 | Deliberación completa (recomendado) |

### Proveedores Soportados

```
┌────────────────────────────────────────────────────────────────┐
│                  PROVEEDORES ENTERPRISE (GCP)                   │
├────────────────┬───────────────────────────────────────────────┤
│ Vertex AI      │ Gemini Pro/Flash (facturación corporativa)    │
│                │ ⭐ RECOMENDADO para compliance y SLA           │
├────────────────┴───────────────────────────────────────────────┤
│                      PROVEEDORES CLOUD                          │
├────────────────┬───────────────────────────────────────────────┤
│ OpenRouter     │ Agregador con 100+ modelos                     │
│ OpenAI         │ GPT-4, GPT-4o, o1-preview                      │
│ Anthropic      │ Claude Sonnet, Claude Opus                     │
│ Google AI      │ Gemini Pro (API pública - uso personal)        │
│ Mistral        │ Mistral Large, Mixtral                         │
│ DeepSeek       │ DeepSeek V3, DeepSeek Coder                    │
│ Groq           │ Inferencia ultra-rápida (Llama, Mixtral)       │
├────────────────┴───────────────────────────────────────────────┤
│                      PROVEEDORES LOCALES                        │
├────────────────┬───────────────────────────────────────────────┤
│ Ollama         │ Llama 3.1, Qwen, Phi, CodeLlama (local)        │
├────────────────┴───────────────────────────────────────────────┤
│                   ENDPOINTS PERSONALIZADOS                      │
├────────────────┬───────────────────────────────────────────────┤
│ Custom OpenAI  │ Cualquier API compatible con OpenAI           │
│                │ (vLLM, LocalAI, LM Studio, etc.)              │
└────────────────┴───────────────────────────────────────────────┘
```

### Búsqueda Web Integrada

| Proveedor | Tipo | Características |
|-----------|------|-----------------|
| DuckDuckGo | Gratuito | Sin API key, rate-limited |
| Tavily | API | Optimizado para IA, async |
| Brave | API | Privacidad, news+web |

**Jina Reader**: Extrae contenido completo de artículos web (configurable 0-10 artículos)

---

## Arquitectura Actual

### Stack Tecnológico

```
┌─────────────────────────────────────────────────────────────────────┐
│                           FRONTEND                                   │
│                                                                      │
│   React 19 + Vite 7                                                  │
│   • SSE Streaming para actualizaciones en tiempo real                │
│   • Tema "Council Chamber" (dark mode elegante)                      │
│   • Componentes: Stage1, Stage2, Stage3, Settings, Sidebar           │
│                                                                      │
│   Puerto: 5173                                                       │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                              HTTP/SSE
                                    │
                                    ▼
┌─────────────────────────────────────────────────────────────────────┐
│                            BACKEND                                   │
│                                                                      │
│   FastAPI + Uvicorn                                                  │
│   • API REST para configuración                                      │
│   • SSE Streaming para deliberación                                  │
│   • Sistema de providers modulares                                   │
│                                                                      │
│   Puerto: 8001                                                       │
└─────────────────────────────────────────────────────────────────────┘
                                    │
                            Múltiples APIs
                                    │
        ┌───────────────────────────┼───────────────────────────┐
        ▼                           ▼                           ▼
┌──────────────┐           ┌──────────────┐           ┌──────────────┐
│   OpenAI     │           │  Anthropic   │           │   Ollama     │
│   Google     │           │   Mistral    │           │   (Local)    │
│   Groq       │           │   DeepSeek   │           │              │
└──────────────┘           └──────────────┘           └──────────────┘
```

### Estructura de Archivos

```
Council/
├── backend/
│   ├── main.py           # FastAPI app, endpoints
│   ├── council.py        # Orquestación de 3 stages
│   ├── settings.py       # Gestión de configuración
│   ├── search.py         # Búsqueda web multi-proveedor
│   ├── storage.py        # Persistencia de conversaciones
│   ├── prompts.py        # Prompts del sistema
│   └── providers/
│       ├── base.py       # Interfaz abstracta
│       ├── openrouter.py
│       ├── openai.py
│       ├── anthropic.py
│       ├── google.py
│       ├── ollama.py
│       └── ...
├── frontend/
│   └── src/
│       ├── App.jsx
│       └── components/
│           ├── Stage1.jsx
│           ├── Stage2.jsx
│           ├── Stage3.jsx
│           ├── Settings.jsx
│           └── ...
└── data/
    ├── settings.json                    # Configuración persistida
    └── conversations/                   # Historial de chats
        └── {conversation_id}.json
```

---

## Propuesta de Arquitectura GCP

### Objetivo

Crear un despliegue donde los usuarios de tu organización:
1. **Accedan a una URL única** (ej: `council.tu-empresa.com`)
2. **Se autentiquen con Google Workspace** (cuenta de trabajo)
3. **Usen el sistema sin configurar API keys** (pre-cargadas)
4. **Tengan su historial de conversaciones** (persistido)

### Diagrama de Arquitectura GCP

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                                    USUARIOS                                          │
│                           (Cuentas Google Workspace)                                 │
└─────────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         │ HTTPS
                                         ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              CLOUD LOAD BALANCER                                     │
│                                                                                      │
│   • SSL/TLS termination (certificado managed)                                        │
│   • Dominio: council.rotoplas.com                                                  │
│   • Health checks                                                                    │
└─────────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                          IDENTITY-AWARE PROXY (IAP)                                  │
│                                                                                      │
│   • Autenticación con Google Workspace                                               │
│   • Solo usuarios del dominio @tu-empresa.com                                        │
│   • No requiere cambios en el código de la app                                       │
│   • Headers inyectados: X-Goog-Authenticated-User-Email                              │
└─────────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              CLOUD RUN (Backend)                                     │
│                                                                                      │
│   Servicio: council-backend                                                          │
│   ┌─────────────────────────────────────────────────────────────────────────────┐   │
│   │  Container: gcr.io/tu-proyecto/council-backend                               │   │
│   │                                                                              │   │
│   │  • FastAPI + Uvicorn                                                         │   │
│   │  • Variables de entorno desde Secret Manager                                 │   │
│   │  • Firestore para persistencia (settings + conversaciones)                   │   │
│   │  • Min instances: 1 (evitar cold starts)                                     │   │
│   │  • Max instances: 10 (auto-scaling)                                          │   │
│   │  • Memory: 2Gi, CPU: 2                                                       │   │
│   └─────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
                    │                                      │
                    │                                      │
          ┌─────────┴─────────┐                  ┌─────────┴─────────┐
          ▼                   ▼                  ▼                   ▼
┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐
│ SECRET MANAGER  │  │   FIRESTORE     │  │ CLOUD STORAGE   │
│                 │  │  (Principal)    │  │   (Opcional)    │
│ • OPENAI_KEY    │  │                 │  │                 │
│ • ANTHROPIC_KEY │  │ • settings      │  │ • Backups       │
│ • GOOGLE_KEY    │  │ • conversations │  │ • Assets        │
│ • GROQ_KEY      │  │ • multi-usuario │  │                 │
│ • TAVILY_KEY    │  │                 │  │                 │
│ • VERTEX_AI     │  │ ~$0.05-5/mes    │  │                 │
└─────────────────┘  └─────────────────┘  └─────────────────┘
          │
          │
          ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              CLOUD RUN (Frontend)                                    │
│                                                                                      │
│   Servicio: council-frontend                                                         │
│   ┌─────────────────────────────────────────────────────────────────────────────┐   │
│   │  Container: gcr.io/tu-proyecto/council-frontend                              │   │
│   │                                                                              │   │
│   │  • Nginx serving React build                                                 │   │
│   │  • Proxy pass /api/* → council-backend                                       │   │
│   │  • Min instances: 1                                                          │   │
│   │  • Memory: 512Mi, CPU: 1                                                     │   │
│   └─────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

### Arquitectura Alternativa: Cloud Run Único (Más Simple)

Para una implementación más simple, podemos usar un solo servicio Cloud Run:

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              CLOUD RUN (Monolito)                                    │
│                                                                                      │
│   Servicio: council-app                                                              │
│   ┌─────────────────────────────────────────────────────────────────────────────┐   │
│   │  Container: gcr.io/tu-proyecto/council-app                                   │   │
│   │                                                                              │   │
│   │  ┌─────────────────────────────────────────────────────────────────────┐    │   │
│   │  │  Nginx                                                               │    │   │
│   │  │  • Sirve React build (/)                                             │    │   │
│   │  │  • Reverse proxy → FastAPI (/api/*)                                  │    │   │
│   │  └─────────────────────────────────────────────────────────────────────┘    │   │
│   │                              │                                               │   │
│   │                              ▼                                               │   │
│   │  ┌─────────────────────────────────────────────────────────────────────┐    │   │
│   │  │  FastAPI + Uvicorn (puerto interno 8001)                             │    │   │
│   │  │  • API REST                                                          │    │   │
│   │  │  • SSE Streaming                                                     │    │   │
│   │  └─────────────────────────────────────────────────────────────────────┘    │   │
│   │                                                                              │   │
│   │  Dockerfile multi-stage:                                                     │   │
│   │  1. Build frontend (npm run build)                                           │   │
│   │  2. Build backend (uv sync)                                                  │   │
│   │  3. Runtime con nginx + uvicorn                                              │   │
│   └─────────────────────────────────────────────────────────────────────────────┘   │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

---

## Componentes GCP Requeridos

### 1. Identity-Aware Proxy (IAP)

**Propósito**: Autenticación con Google Workspace sin modificar código

```yaml
# Configuración IAP
iap:
  oauth2_client_id: "xxx.apps.googleusercontent.com"
  oauth2_client_secret: "xxx"

access_policy:
  - members:
    - "domain:rotoplas.com"  # Todos del dominio (no recomendado)
    # O específicos:
    - "user:usuario@trotoplas.com"
    - "group:equipo-ai@rotoplas.com"
  role: "roles/iap.httpsResourceAccessor"
```

**Headers que IAP inyecta**:
```
X-Goog-Authenticated-User-Email: accounts.google.com:usuario@rotoplas.com
X-Goog-Authenticated-User-ID: accounts.google.com:1234567890
X-Goog-IAP-JWT-Assertion: <JWT token>
```

### 2. Secret Manager

**Propósito**: Almacenamiento seguro de API keys

```bash
# Crear secretos
gcloud secrets create openai-api-key --data-file=- <<< "sk-xxx"
gcloud secrets create anthropic-api-key --data-file=- <<< "sk-ant-xxx"
gcloud secrets create google-api-key --data-file=- <<< "AIzaxxx"
gcloud secrets create groq-api-key --data-file=- <<< "gsk_xxx"
gcloud secrets create tavily-api-key --data-file=- <<< "tvly-xxx"
gcloud secrets create openrouter-api-key --data-file=- <<< "sk-or-xxx"
```

**Montaje en Cloud Run**:
```yaml
env:
  - name: OPENAI_API_KEY
    valueFrom:
      secretKeyRef:
        name: openai-api-key
        key: latest
  - name: ANTHROPIC_API_KEY
    valueFrom:
      secretKeyRef:
        name: anthropic-api-key
        key: latest
  # ... más keys
```

### 3. Firestore (Persistencia) - RECOMENDADO

**Propósito**: Almacenar settings y conversaciones de forma escalable y económica

**Por qué Firestore en lugar de Filestore:**
| Aspecto | Filestore | Firestore |
|---------|-----------|-----------|
| **Costo mínimo** | ~$200/mes (1TB HDD) | ~$0.05-5/mes (pago por uso) |
| **Escalabilidad** | Manual | Automática |
| **Multi-tenancy** | Requiere lógica de paths | Nativo con colecciones |
| **Backup** | Manual | Automático |
| **Latencia** | Baja (NFS) | Baja (native GCP) |

```bash
# Habilitar Firestore
gcloud firestore databases create --location=us-central1

# Estructura de colecciones:
# /settings/{user_email} - Configuración por usuario
# /conversations/{conversation_id} - Conversaciones
# /conversations/{conversation_id}/messages/{message_id} - Mensajes
```

**Reglas de seguridad** (firestore.rules):
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    // Solo usuarios autenticados vía IAP
    match /settings/{userEmail} {
      allow read, write: if request.auth.token.email == userEmail;
    }
    match /conversations/{convId} {
      allow read, write: if request.auth != null
        && resource.data.user_email == request.auth.token.email;
    }
  }
}
```

**Modificación requerida en backend** (`backend/storage.py`):
```python
# Cambiar de JSON files a Firestore
from google.cloud import firestore

db = firestore.Client()

async def save_conversation(user_email: str, conversation: dict):
    doc_ref = db.collection('conversations').document(conversation['id'])
    doc_ref.set({
        **conversation,
        'user_email': user_email,
        'updated_at': firestore.SERVER_TIMESTAMP
    })

async def get_user_conversations(user_email: str):
    docs = db.collection('conversations')\
             .where('user_email', '==', user_email)\
             .order_by('updated_at', direction=firestore.Query.DESCENDING)\
             .stream()
    return [doc.to_dict() for doc in docs]
```

### 4. Vertex AI (Google Gemini Enterprise)

**Propósito**: Usar modelos de Google con facturación corporativa integrada

**Por qué Vertex AI en lugar de Google AI Studio (API pública):**
| Aspecto | AI Studio (actual) | Vertex AI |
|---------|-------------------|-----------|
| **Facturación** | API key personal | Factura corporativa GCP |
| **Compliance** | Datos van a Google público | Datos en tu proyecto GCP |
| **SLA** | Sin SLA | 99.9% SLA |
| **Modelos** | Gemini Pro/Flash | Gemini + Claude + otros |
| **Audit logs** | Limitado | Cloud Audit Logs completo |

```bash
# Habilitar Vertex AI
gcloud services enable aiplatform.googleapis.com

# El backend usa Service Account, no API key
# No necesita secreto adicional - usa ADC (Application Default Credentials)
```

**Modificación requerida** (`backend/providers/google.py`):
```python
# Cambiar de google.generativeai a Vertex AI SDK
import vertexai
from vertexai.generative_models import GenerativeModel

# Inicializar con proyecto GCP
vertexai.init(project="tu-proyecto", location="us-central1")

class VertexAIProvider(LLMProvider):
    async def query(self, model_id: str, messages: list, **kwargs):
        # model_id ejemplo: "vertex:gemini-1.5-pro"
        model_name = model_id.split(":")[1]
        model = GenerativeModel(model_name)

        # Convertir formato de mensajes
        contents = self._convert_messages(messages)

        response = await model.generate_content_async(
            contents,
            generation_config={
                "temperature": kwargs.get("temperature", 0.5),
                "max_output_tokens": 8192,
            }
        )

        return {
            "content": response.text,
            "model": model_id,
            "usage": {
                "prompt_tokens": response.usage_metadata.prompt_token_count,
                "completion_tokens": response.usage_metadata.candidates_token_count,
            }
        }
```

**Nuevo prefijo de modelo**: `vertex:gemini-1.5-pro`, `vertex:gemini-1.5-flash`

### 5. Cloud Run

**Configuración Backend**:
```yaml
# cloud-run-backend.yaml
apiVersion: serving.knative.dev/v1
kind: Service
metadata:
  name: council-backend
spec:
  template:
    metadata:
      annotations:
        autoscaling.knative.dev/minScale: "1"
        autoscaling.knative.dev/maxScale: "10"
        run.googleapis.com/execution-environment: gen2
    spec:
      containerConcurrency: 100
      timeoutSeconds: 900  # 15 min para deliberaciones largas
      containers:
        - image: gcr.io/TU_PROYECTO/council-backend
          ports:
            - containerPort: 8001
          resources:
            limits:
              memory: 2Gi
              cpu: "2"
          env:
            - name: OPENAI_API_KEY
              valueFrom:
                secretKeyRef:
                  name: openai-api-key
                  key: latest
            # ... más secretos
```

### 5. Cloud Load Balancer + DNS

```bash
# Reservar IP estática
gcloud compute addresses create council-ip --global

# Crear certificado managed
gcloud compute ssl-certificates create council-cert \
  --domains=council.rotoplas.com \
  --global

# Configurar DNS (en Cloud DNS o tu proveedor)
# A record: council.rotoplas.com → IP reservada
```

---

## Flujo de Autenticación

### Flujo Completo del Usuario

```
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                   │
│  1. Usuario navega a council.rotoplas.com                                       │
│                                                                                   │
└──────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                   │
│  2. IAP detecta que no hay sesión → Redirige a Google Sign-In                     │
│                                                                                   │
│     ┌─────────────────────────────────────────────────────────────────────┐      │
│     │  Google Sign-In                                                      │      │
│     │                                                                      │      │
│     │  Iniciar sesión con tu cuenta de Google                              │      │
│     │                                                                      │      │
│     │  [usuario@rotoplas.com]                                            │      │
│     │  [••••••••••••••]                                                    │      │
│     │                                                                      │      │
│     │  [Siguiente]                                                         │      │
│     └─────────────────────────────────────────────────────────────────────┘      │
│                                                                                   │
└──────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                   │
│  3. IAP verifica:                                                                 │
│     ✓ Usuario pertenece al dominio rotoplas.com                                 │
│     ✓ Usuario tiene permiso IAP (rol iap.httpsResourceAccessor)                   │
│                                                                                   │
└──────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                   │
│  4. IAP inyecta headers y permite acceso:                                         │
│                                                                                   │
│     X-Goog-Authenticated-User-Email: accounts.google.com:usuario@tu-empresa.com   │
│     X-Goog-IAP-JWT-Assertion: eyJhbGciOiJSUzI1NiI...                              │
│                                                                                   │
└──────────────────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
┌──────────────────────────────────────────────────────────────────────────────────┐
│                                                                                   │
│  5. Usuario accede a la aplicación:                                               │
│                                                                                   │
│     • API keys ya configuradas (Secret Manager → env vars)                        │
│     • Settings por defecto cargados                                               │
│     • Historial de conversaciones disponible                                      │
│     • Listo para usar inmediatamente                                              │
│                                                                                   │
└──────────────────────────────────────────────────────────────────────────────────┘
```

### Opcional: Multi-tenancy por Usuario

Si quieres que cada usuario tenga su propio historial y configuración:

```python
# backend/main.py - Modificación para multi-tenancy

from fastapi import Request

def get_user_email(request: Request) -> str:
    """Extrae email del usuario desde headers de IAP"""
    header = request.headers.get("X-Goog-Authenticated-User-Email", "")
    # Formato: "accounts.google.com:usuario@dominio.com"
    if header.startswith("accounts.google.com:"):
        return header.split(":")[1]
    return "anonymous"

def get_user_data_path(request: Request) -> str:
    """Retorna path de datos específico para el usuario"""
    email = get_user_email(request)
    # Hash del email para el directorio (evitar caracteres especiales)
    user_hash = hashlib.md5(email.encode()).hexdigest()[:12]
    return f"/app/data/users/{user_hash}"
```

---

## Gestión de API Keys

### Estrategia: API Keys Centralizadas

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                         SECRET MANAGER (Organizacional)                              │
│                                                                                      │
│   ┌─────────────────┐   ┌─────────────────┐   ┌─────────────────┐                   │
│   │ openai-api-key  │   │anthropic-api-key│   │ google-api-key  │                   │
│   │                 │   │                 │   │                 │                   │
│   │ sk-proj-xxx     │   │ sk-ant-xxx      │   │ AIzaSy-xxx      │                   │
│   │                 │   │                 │   │                 │                   │
│   │ Billing: Corp   │   │ Billing: Corp   │   │ Billing: Corp   │                   │
│   └─────────────────┘   └─────────────────┘   └─────────────────┘                   │
│                                                                                      │
│   ┌─────────────────┐   ┌─────────────────┐   ┌─────────────────┐                   │
│   │  groq-api-key   │   │ tavily-api-key  │   │openrouter-key   │                   │
│   │                 │   │                 │   │                 │                   │
│   │ gsk_xxx         │   │ tvly-xxx        │   │ sk-or-xxx       │                   │
│   └─────────────────┘   └─────────────────┘   └─────────────────┘                   │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
                                         │
                              Cloud Run accede vía
                              Service Account con
                              roles/secretmanager.secretAccessor
                                         │
                                         ▼
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                              CLOUD RUN                                               │
│                                                                                      │
│   Variables de entorno inyectadas automáticamente:                                   │
│                                                                                      │
│   OPENAI_API_KEY=sk-proj-xxx                                                         │
│   ANTHROPIC_API_KEY=sk-ant-xxx                                                       │
│   GOOGLE_API_KEY=AIzaSy-xxx                                                          │
│   GROQ_API_KEY=gsk_xxx                                                               │
│   TAVILY_API_KEY=tvly-xxx                                                            │
│   OPENROUTER_API_KEY=sk-or-xxx                                                       │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

### Modificación Requerida: Backend

El backend actual lee API keys desde `data/settings.json`. Para GCP necesitamos priorizar environment variables:

```python
# backend/config.py - Nueva función

import os

def get_api_key(provider: str) -> str | None:
    """
    Obtiene API key con prioridad:
    1. Variable de entorno (producción GCP)
    2. settings.json (desarrollo local)
    """
    env_mapping = {
        "openai": "OPENAI_API_KEY",
        "anthropic": "ANTHROPIC_API_KEY",
        "google": "GOOGLE_API_KEY",
        "groq": "GROQ_API_KEY",
        "tavily": "TAVILY_API_KEY",
        "brave": "BRAVE_API_KEY",
        "openrouter": "OPENROUTER_API_KEY",
    }

    env_var = env_mapping.get(provider)
    if env_var:
        env_value = os.environ.get(env_var)
        if env_value:
            return env_value

    # Fallback a settings.json
    from .settings import get_settings
    settings = get_settings()
    return getattr(settings, f"{provider}_api_key", None)
```

### Configuración de Billing

**Recomendación**: Usar una cuenta de facturación corporativa con:

1. **Presupuestos y Alertas** en cada proveedor
2. **Rate Limits** apropiados
3. **Monitoreo** de uso por usuario (opcional)

```bash
# Ejemplo: Límites en OpenAI
# En tu cuenta de OpenAI:
# - Usage Limits: $500/month
# - Rate Limits: 10,000 RPM
```

---

## Implementación Paso a Paso

### Fase 1: Preparación del Proyecto GCP

```bash
# 1. Crear proyecto
gcloud projects create council-llm-prod --name="LLM Council Production"

# 2. Habilitar APIs necesarias
gcloud services enable \
  run.googleapis.com \
  secretmanager.googleapis.com \
  iap.googleapis.com \
  compute.googleapis.com \
  firestore.googleapis.com \
  aiplatform.googleapis.com \
  cloudbuild.googleapis.com \
  artifactregistry.googleapis.com

# 3. Crear base de datos Firestore
gcloud firestore databases create --location=us-central1

# 4. Configurar región por defecto
gcloud config set run/region us-central1
```

### Fase 2: Crear secrets

```bash
# Crear secretos para API keys
echo -n "sk-proj-xxx" | gcloud secrets create openai-api-key --data-file=-
echo -n "sk-ant-xxx" | gcloud secrets create anthropic-api-key --data-file=-
echo -n "AIzaSy-xxx" | gcloud secrets create google-api-key --data-file=-
echo -n "gsk_xxx" | gcloud secrets create groq-api-key --data-file=-
echo -n "tvly-xxx" | gcloud secrets create tavily-api-key --data-file=-
echo -n "sk-or-xxx" | gcloud secrets create openrouter-api-key --data-file=-

# Dar acceso al Service Account de Cloud Run
gcloud secrets add-iam-policy-binding openai-api-key \
  --member="serviceAccount:PROJECT_NUMBER-compute@developer.gserviceaccount.com" \
  --role="roles/secretmanager.secretAccessor"
# Repetir para cada secreto...
```

### Fase 3: Crear Dockerfile

```dockerfile
# Dockerfile (en raíz del proyecto)

# ============================================
# Stage 1: Build Frontend
# ============================================
FROM node:20-alpine AS frontend-builder

WORKDIR /app/frontend
COPY frontend/package*.json ./
RUN npm ci
COPY frontend/ ./
RUN npm run build

# ============================================
# Stage 2: Build Backend
# ============================================
FROM python:3.12-slim AS backend-builder

WORKDIR /app

# Instalar uv
RUN pip install uv

# Copiar dependencias
COPY pyproject.toml uv.lock ./
RUN uv sync --frozen --no-dev

# Copiar código backend
COPY backend/ ./backend/

# ============================================
# Stage 3: Production Runtime
# ============================================
FROM python:3.12-slim AS runtime

# Instalar nginx y supervisord
RUN apt-get update && apt-get install -y nginx supervisor && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Copiar backend con dependencias
COPY --from=backend-builder /app/.venv /app/.venv
COPY --from=backend-builder /app/backend /app/backend

# Copiar frontend build
COPY --from=frontend-builder /app/frontend/dist /usr/share/nginx/html

# Copiar configuración
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

# Crear directorio de datos
RUN mkdir -p /app/data

# Variables de entorno
ENV PATH="/app/.venv/bin:$PATH"
ENV PYTHONPATH="/app"

# Exponer puerto (Cloud Run usa 8080 por defecto)
EXPOSE 8080

# Iniciar supervisord (maneja nginx + uvicorn)
CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
```

### Fase 4: Configuraciones Docker

```nginx
# docker/nginx.conf

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;

    # Logs
    access_log /dev/stdout;
    error_log /dev/stderr;

    server {
        listen 8080;
        server_name _;

        # Servir frontend
        root /usr/share/nginx/html;
        index index.html;

        # SPA routing
        location / {
            try_files $uri $uri/ /index.html;
        }

        # Proxy API al backend
        location /api/ {
            proxy_pass http://127.0.0.1:8001;
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;

            # SSE support
            proxy_set_header Connection '';
            proxy_buffering off;
            proxy_cache off;
            chunked_transfer_encoding off;

            # Timeouts largos para deliberaciones
            proxy_read_timeout 900s;
            proxy_send_timeout 900s;
        }
    }
}
```

```ini
# docker/supervisord.conf

[supervisord]
nodaemon=true
user=root

[program:nginx]
command=nginx -g "daemon off;"
autostart=true
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:uvicorn]
command=/app/.venv/bin/python -m uvicorn backend.main:app --host 127.0.0.1 --port 8001
directory=/app
autostart=true
autorestart=true
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
```

### Fase 5: Build y Deploy

```bash
# 1. Build imagen
gcloud builds submit --tag gcr.io/TU_PROYECTO/council-app

# 2. Deploy a Cloud Run
gcloud run deploy council-app \
  --image gcr.io/TU_PROYECTO/council-app \
  --platform managed \
  --region us-central1 \
  --memory 2Gi \
  --cpu 2 \
  --timeout 900 \
  --min-instances 1 \
  --max-instances 10 \
  --allow-unauthenticated \
  --set-secrets="OPENAI_API_KEY=openai-api-key:latest,ANTHROPIC_API_KEY=anthropic-api-key:latest,GOOGLE_API_KEY=google-api-key:latest,GROQ_API_KEY=groq-api-key:latest,TAVILY_API_KEY=tavily-api-key:latest,OPENROUTER_API_KEY=openrouter-api-key:latest"
```

### Fase 6: Configurar IAP

```bash
# 1. Crear OAuth consent screen (en Console)
# Console → APIs & Services → OAuth consent screen
# - User Type: Internal (solo tu org)
# - App name: LLM Council
# - Support email: tu-email
# - Authorized domains: tu-empresa.com

# 2. Crear OAuth client ID
# Console → APIs & Services → Credentials → Create OAuth Client ID
# - Application type: Web application
# - Authorized redirect URIs:
#   https://iap.googleapis.com/v1/oauth/clientIds/CLIENT_ID:handleRedirect

# 3. Habilitar IAP en el backend service
gcloud compute backend-services update council-backend-service \
  --iap=enabled,oauth2-client-id=CLIENT_ID,oauth2-client-secret=CLIENT_SECRET \
  --global

# 4. Agregar miembros autorizados
gcloud iap web add-iam-policy-binding \
  --resource-type=backend-services \
  --service=council-backend-service \
  --member="domain:rotoplas.com" \
  --role="roles/iap.httpsResourceAccessor"
```

### Fase 7: Configurar Dominio

```bash
# 1. Reservar IP estática global
gcloud compute addresses create council-ip --global

# 2. Obtener la IP
gcloud compute addresses describe council-ip --global --format="get(address)"

# 3. Configurar DNS (en tu proveedor o Cloud DNS)
# A record: council.rotoplas.com → IP_RESERVADA

# 4. Crear certificado SSL managed
gcloud compute ssl-certificates create council-cert \
  --domains=council.rotoplas.com \
  --global

# 5. Crear URL map, target proxy, forwarding rule
# (Ver documentación de Google para Load Balancer completo)
```

---

## Estimación de Costos

### Costos GCP Mensuales (Estimados)

| Componente | Especificación | Costo/Mes |
|------------|----------------|-----------|
| **Cloud Run** | 2 vCPU, 2GB RAM, min 1 instancia | ~$30-100 |
| **Load Balancer** | Global HTTP(S) | ~$18 |
| **Cloud Armor** | Security policies (opcional) | ~$5 |
| **Secret Manager** | 8 secretos, 10K accesos | ~$1 |
| **Firestore** | ~10K docs, 100K reads/mes | ~$1-5 |
| **Networking** | Egress ~50GB | ~$5 |
| **IAP** | Gratuito | $0 |
| **SSL Certificate** | Managed | $0 |

**Total GCP**: ~$60-135/mes (ahorro de ~$200 vs Filestore)

### Costos LLM APIs (Variables)

| Proveedor | Uso Estimado (1000 queries/mes) | Costo/Mes |
|-----------|--------------------------------|-----------|
| **Vertex AI (Gemini)** | 10M tokens | ~$30-60 (facturación corporativa) |
| OpenAI (GPT-4o) | 10M tokens | ~$50-100 |
| Anthropic (Claude) | 10M tokens | ~$50-100 |
| Groq | 10M tokens | ~$5-10 |
| OpenRouter | Pass-through | ~$50-100 |

**Total APIs**: ~$185-370/mes (muy variable según uso)

### Resumen de Costos

| Escenario | Infraestructura GCP | APIs LLM | Total |
|-----------|---------------------|----------|-------|
| **Mínimo** (10 usuarios, uso ligero) | ~$60/mes | ~$100/mes | **~$160/mes** |
| **Típico** (50 usuarios, uso moderado) | ~$100/mes | ~$250/mes | **~$350/mes** |
| **Alto** (100+ usuarios, uso intensivo) | ~$135/mes | ~$500/mes | **~$635/mes** |

> **Nota**: Usar Firestore en lugar de Filestore ahorra ~$2,400 USD/año

---

## Seguridad y Compliance

### Checklist de Seguridad

- [ ] **Autenticación**: IAP con Google Workspace
- [ ] **Autorización**: Solo dominio corporativo
- [ ] **Secretos**: Secret Manager (no en código)
- [ ] **Networking**: VPC, no IPs públicas internas
- [ ] **Logging**: Cloud Audit Logs habilitados
- [ ] **Encripción**: TLS 1.3 en tránsito, AES-256 en reposo

### Consideraciones de Datos

```
┌─────────────────────────────────────────────────────────────────────────────────────┐
│                           FLUJO DE DATOS SENSIBLES                                   │
│                                                                                      │
│   Usuario                                                                            │
│      │                                                                               │
│      │ Pregunta (puede contener datos sensibles)                                     │
│      ▼                                                                               │
│   Cloud Run                                                                          │
│      │                                                                               │
│      │ ⚠️ Datos enviados a APIs externas:                                            │
│      │   - Vertex AI (tu proyecto GCP - datos quedan en GCP)                         │
│      │   - OpenAI (USA)                                                              │
│      │   - Anthropic (USA)                                                           │
│      │   - Groq (USA)                                                                │
│      ▼                                                                               │
│   APIs procesan datos                                                                │
│      │                                                                               │
│      │ Respuestas almacenadas en Firestore                                           │
│      ▼                                                                               │
│   Firestore (en tu región GCP, encriptado)                                                       │
│                                                                                      │
└─────────────────────────────────────────────────────────────────────────────────────┘
```

**Recomendaciones**:
1. **Política de uso**: Informar a usuarios que datos van a APIs externas
2. **No PII**: Instruir usuarios a no enviar datos personales
3. **Retención**: Configurar eliminación automática de conversaciones antiguas
4. **Audit Logs**: Revisar accesos periódicamente

---

## Modificaciones de Código Requeridas

Para el despliegue en GCP, se necesitan las siguientes modificaciones al código actual:

### 1. Nuevo provider: Vertex AI (`backend/providers/vertex.py`)

```python
"""Vertex AI provider para modelos Gemini con facturación corporativa."""
import vertexai
from vertexai.generative_models import GenerativeModel, Part
from .base import LLMProvider

class VertexAIProvider(LLMProvider):
    def __init__(self, project_id: str, location: str = "us-central1"):
        vertexai.init(project=project_id, location=location)

    async def query(self, model_id: str, messages: list, **kwargs):
        model_name = model_id.replace("vertex:", "")
        model = GenerativeModel(model_name)

        contents = self._convert_messages(messages)
        response = await model.generate_content_async(
            contents,
            generation_config={
                "temperature": kwargs.get("temperature", 0.5),
                "max_output_tokens": 8192,
            }
        )

        return {
            "content": response.text,
            "model": model_id,
        }

    def _convert_messages(self, messages):
        # Convertir formato OpenAI a formato Vertex
        contents = []
        for msg in messages:
            role = "user" if msg["role"] == "user" else "model"
            contents.append({"role": role, "parts": [msg["content"]]})
        return contents

    def get_models(self):
        return [
            {"id": "vertex:gemini-1.5-pro", "name": "Gemini 1.5 Pro (Vertex)"},
            {"id": "vertex:gemini-1.5-flash", "name": "Gemini 1.5 Flash (Vertex)"},
            {"id": "vertex:gemini-2.0-flash-exp", "name": "Gemini 2.0 Flash (Vertex)"},
        ]
```

### 2. Storage con Firestore (`backend/storage_firestore.py`)

```python
"""Storage adapter para Google Cloud Firestore."""
from google.cloud import firestore
from datetime import datetime

db = firestore.Client()

class FirestoreStorage:
    @staticmethod
    async def save_conversation(user_email: str, conversation: dict):
        doc_ref = db.collection('conversations').document(conversation['id'])
        doc_ref.set({
            **conversation,
            'user_email': user_email,
            'updated_at': firestore.SERVER_TIMESTAMP
        })

    @staticmethod
    async def get_conversation(conversation_id: str, user_email: str):
        doc = db.collection('conversations').document(conversation_id).get()
        if doc.exists:
            data = doc.to_dict()
            if data.get('user_email') == user_email:
                return data
        return None

    @staticmethod
    async def list_conversations(user_email: str):
        docs = db.collection('conversations')\
                 .where('user_email', '==', user_email)\
                 .order_by('updated_at', direction=firestore.Query.DESCENDING)\
                 .limit(50)\
                 .stream()
        return [{'id': doc.id, **doc.to_dict()} for doc in docs]

    @staticmethod
    async def delete_conversation(conversation_id: str, user_email: str):
        doc_ref = db.collection('conversations').document(conversation_id)
        doc = doc_ref.get()
        if doc.exists and doc.to_dict().get('user_email') == user_email:
            doc_ref.delete()
            return True
        return False

    @staticmethod
    async def get_settings(user_email: str):
        doc = db.collection('settings').document(user_email).get()
        return doc.to_dict() if doc.exists else {}

    @staticmethod
    async def save_settings(user_email: str, settings: dict):
        db.collection('settings').document(user_email).set(settings)
```

### 3. Utilidad para extraer usuario de IAP (`backend/auth.py`)

```python
"""Utilidades de autenticación para IAP."""
from fastapi import Request

def get_user_email(request: Request) -> str:
    """Extrae el email del usuario desde headers de IAP."""
    header = request.headers.get("X-Goog-Authenticated-User-Email", "")
    if header.startswith("accounts.google.com:"):
        return header.split(":", 1)[1]
    # Fallback para desarrollo local
    return "local@development.com"

def get_user_id(request: Request) -> str:
    """Extrae el ID único del usuario desde headers de IAP."""
    header = request.headers.get("X-Goog-Authenticated-User-ID", "")
    if header.startswith("accounts.google.com:"):
        return header.split(":", 1)[1]
    return "local-dev"
```

### 4. Dependencias adicionales (`pyproject.toml`)

```toml
[project.dependencies]
# ... existentes ...
google-cloud-firestore = "^2.16.0"
google-cloud-aiplatform = "^1.50.0"
```

### 5. Variables de entorno para producción

```bash
# En Cloud Run, estas se configuran automáticamente:
GOOGLE_CLOUD_PROJECT=tu-proyecto-gcp
# Para Vertex AI, usa ADC (Application Default Credentials)
# No necesita API key - usa el Service Account de Cloud Run
```

---

## Próximos Pasos

### Inmediatos

1. **Crear proyecto GCP** con billing
2. **Obtener API keys** de todos los proveedores
3. **Modificar código** para leer env vars
4. **Build y test** local con Docker

### Corto Plazo

5. **Modificar backend** para Firestore y Vertex AI
6. **Deploy inicial** sin IAP (testing)
7. **Configurar IAP** con dominio temporal
8. **Configurar dominio** final y SSL
9. **Testing** con usuarios piloto

### Mejoras Futuras

- [ ] Dashboards de uso (Cloud Monitoring)
- [ ] Rate limiting por usuario
- [ ] Exportación de conversaciones a PDF

---

## Resumen Ejecutivo

| Aspecto | Solución |
|---------|----------|
| **Hosting** | Cloud Run (serverless, auto-scaling) |
| **Autenticación** | Identity-Aware Proxy + Google Workspace |
| **Secretos** | Secret Manager (API keys centralizadas) |
| **Persistencia** | Firestore (serverless, multi-tenant) |
| **Google AI** | Vertex AI (facturación corporativa) |
| **SSL** | Managed Certificate + Load Balancer |
| **Dominio** | council.rotoplas.com |
| **Costo estimado** | **~$60-135/mes GCP** + ~$185-370/mes APIs |

**Resultado**: Los usuarios de tu organización podrán acceder a `council.tu-empresa.com`, autenticarse con su cuenta de Google del trabajo, y usar el sistema de deliberación LLM inmediatamente sin ninguna configuración.
