# ==============================================
# QAZAN-AI-TRADING-PRO-MAX — Production Dockerfile
# Node.js 22 + Python 3.11 + libgomp1
# متوافق مع: Docker المحلي + Google Cloud Run
# ==============================================

# --------------------------
# المرحلة 1: بناء الواجهة الأمامية
# --------------------------
FROM node:22-bookworm-slim AS frontend-builder

WORKDIR /app

COPY package*.json ./
COPY tsconfig*.json ./
COPY vite.config.* ./
COPY index.html ./
COPY public ./public
COPY scripts ./scripts
COPY src ./src

RUN npm install --no-audit --no-fund
RUN NODE_ENV=production npm run build
RUN npm prune --omit=dev

# --------------------------
# المرحلة 2: الصورة النهائية الكاملة
# --------------------------
FROM python:3.11-slim-bookworm

RUN apt-get update && apt-get install -y --no-install-recommends \
    libgomp1 \
    libstdc++6 \
    libatomic1 \
    curl \
    && rm -rf /var/lib/apt/lists/*

COPY --from=frontend-builder /usr/local/bin/node /usr/local/bin/
COPY --from=frontend-builder /usr/local/lib/node_modules /usr/local/lib/node_modules

WORKDIR /app

COPY backend/requirements.txt ./backend/
RUN pip install --no-cache-dir -r ./backend/requirements.txt

COPY backend ./backend
COPY --from=frontend-builder /app/dist ./dist
COPY --from=frontend-builder /app/public ./public
COPY --from=frontend-builder /app/scripts ./scripts
COPY --from=frontend-builder /app/node_modules ./node_modules
COPY server.ts ./
COPY package*.json ./

ENV PYTHONPATH=/app/backend
ENV NODE_ENV=production
ENV PORT=3000
ENV PYTHONUNBUFFERED=1
ENV QAZAN_BACKEND_PORT=8001

EXPOSE 3000

CMD ["node", "server.ts"]
