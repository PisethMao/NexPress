
# Stage 1: Dependencies
FROM node:22-alpine AS deps

WORKDIR /app

RUN apk upgrade --no-cache \
    && apk add --no-cache libc6-compat

COPY package.json package-lock.json ./

RUN npm ci


# Stage 2: Builder
FROM node:22-alpine AS builder

WORKDIR /app

COPY --from=deps /app/node_modules ./node_modules
COPY . .

ENV NEXT_TELEMETRY_DISABLED=1

RUN npm run build


# Stage 3: Runner
FROM node:22-alpine AS runner

WORKDIR /app

RUN apk upgrade --no-cache

ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME=0.0.0.0
ENV PORT=3000

RUN addgroup --system --gid 1001 nodejs \
    && adduser --system --uid 1001 --ingroup nodejs nextjs

COPY --from=builder --chown=nextjs:nodejs /app/public ./public
COPY --from=builder --chown=nextjs:nodejs /app/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/.next/static ./.next/static

RUN mkdir -p .next/cache \
    && chown nextjs:nodejs .next/cache

USER nextjs

EXPOSE 3000

CMD ["node", "server.js"]
