# Stage 1: Dependencies
# Usar a imagem do Alpine para reduzir tamanho base (~5MB vs ~900MB do node:20 padrão)
FROM node:20-alpine AS deps

WORKDIR /app

# Copiar package*.json ANTES do código para aproveitar layer cache
# Se dependências não mudarem, essa layer será reusada
COPY package*.json ./

# npm ci é mais rápido e determinístico que npm install
# --only=production instala apenas dependências de produção
# --force limpa cache desnecessário
RUN npm ci --only=production && \
    npm cache clean --force

# Stage 2: Build
# Instala devDependencies e compila aplicação se necessário
FROM node:20-alpine AS build

WORKDIR /app

# Copiar package files
COPY package*.json ./

# Instalar todas as dependências (incluindo devDependencies)
RUN npm ci

# Copiar código-fonte
COPY . .

# Stage 3: Production
# Imagem final mínima apenas com o necessário
FROM node:20-alpine AS production

WORKDIR /app

# Criar usuário não-root para segurança
# nodejs:nodejs com UID/GID 1001
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001 -G nodejs

# Copiar node_modules do stage deps (apenas produção)
COPY --from=deps --chown=nodejs:nodejs /app/node_modules ./node_modules

# Copiar código da aplicação do stage build
# Se houver build (TypeScript), copiar apenas dist/
# Caso contrário, copiar src/
COPY --from=build --chown=nodejs:nodejs /app/src ./src
COPY --from=build --chown=nodejs:nodejs /app/package*.json ./

# Variáveis de ambiente
ENV NODE_ENV=production \
    PORT=3000

# Expor porta da aplicação
EXPOSE 3000

# Trocar para usuário não-root
USER nodejs

# Healthcheck para monitoramento
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
    CMD node -e "require('http').get('http://localhost:3000/health', (r) => {process.exit(r.statusCode === 200 ? 0 : 1)})"

# Executar aplicação
# Usar exec form para garantir que o processo receba sinais corretamente
CMD ["node", "src/index.js"]
