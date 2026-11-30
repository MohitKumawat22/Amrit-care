# AmritCare — production image for AWS (EC2 / Lightsail / ECS)
# Two targets:
#   web    → Next.js standalone server on :3000
#   worker → scripts/call-worker.js (scheduled Twilio calls, polls every 30s)

ARG NODE_VERSION=22

# ---------- all deps (for building) ----------
FROM node:${NODE_VERSION}-slim AS deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --no-audit --no-fund

# ---------- production-only deps (for the worker) ----------
FROM node:${NODE_VERSION}-slim AS prod-deps
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci --omit=dev --no-audit --no-fund

# ---------- build ----------
FROM node:${NODE_VERSION}-slim AS builder
WORKDIR /app
COPY --from=deps /app/node_modules ./node_modules
COPY . .
# NEXT_PUBLIC_* values are baked into the JS bundle at build time,
# so they must be passed as build args (docker-compose does this from .env).
ARG NEXT_PUBLIC_SUPABASE_URL
ARG NEXT_PUBLIC_DEEPGRAM_API_KEY
ENV NEXT_PUBLIC_SUPABASE_URL=$NEXT_PUBLIC_SUPABASE_URL \
    NEXT_PUBLIC_DEEPGRAM_API_KEY=$NEXT_PUBLIC_DEEPGRAM_API_KEY \
    NEXT_TELEMETRY_DISABLED=1
RUN npm run build

# ---------- web runtime ----------
FROM node:${NODE_VERSION}-slim AS web
WORKDIR /app
ENV NODE_ENV=production \
    NEXT_TELEMETRY_DISABLED=1 \
    PORT=3000 \
    HOSTNAME=0.0.0.0
COPY --from=builder --chown=node:node /app/public ./public
COPY --from=builder --chown=node:node /app/.next/standalone ./
COPY --from=builder --chown=node:node /app/.next/static ./.next/static
USER node
EXPOSE 3000
HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
  CMD node -e "fetch('http://127.0.0.1:3000/').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))"
CMD ["node", "server.js"]

# ---------- call worker runtime ----------
FROM node:${NODE_VERSION}-slim AS worker
WORKDIR /app
ENV NODE_ENV=production
COPY --from=prod-deps --chown=node:node /app/node_modules ./node_modules
COPY --chown=node:node package.json ./
COPY --chown=node:node scripts ./scripts
USER node
CMD ["node", "scripts/call-worker.js"]
