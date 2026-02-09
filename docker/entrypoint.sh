#!/bin/bash
set -e

# Create data directory if it doesn't exist (for local volume mount)
mkdir -p /app/data/conversations

echo "============================================"
echo "  LLM Council Plus - Docker Container"
echo "============================================"
echo ""
echo "  Frontend + Backend on port 8080"
echo ""

# Show which API keys are configured (without revealing values)
echo "  API Keys configured:"
[ -n "$OPENROUTER_API_KEY" ]  && echo "    - OpenRouter" || true
[ -n "$OPENAI_API_KEY" ]      && echo "    - OpenAI" || true
[ -n "$ANTHROPIC_API_KEY" ]   && echo "    - Anthropic" || true
[ -n "$GOOGLE_API_KEY" ]      && echo "    - Google" || true
[ -n "$GROQ_API_KEY" ]        && echo "    - Groq" || true
[ -n "$MISTRAL_API_KEY" ]     && echo "    - Mistral" || true
[ -n "$DEEPSEEK_API_KEY" ]    && echo "    - DeepSeek" || true
[ -n "$TAVILY_API_KEY" ]      && echo "    - Tavily (search)" || true
[ -n "$BRAVE_API_KEY" ]       && echo "    - Brave (search)" || true
echo ""
echo "============================================"

# Start supervisord (manages nginx + uvicorn)
exec /usr/bin/supervisord -c /etc/supervisor/conf.d/supervisord.conf
