# Teste 5 - Resolução de Problemas

## Cenário

Após um deploy em produção, o time reporta que a API está respondendo `500 Internal Server Error` em várias requisições. Simultaneamente, o banco MySQL apresenta consumo alto de CPU e memória.

## 1. Primeiras Verificações

A primeira etapa do troubleshooting é fazer o diagnóstico rápido do problema para identificar a causa raiz. Seguiria a seguinte ordem de investigação:

### Verificar logs da aplicação

Começaria verificando os logs dos pods da API para identificar os erros específicos que estão causando o status 500. Conforme a documentação do Kubernetes sobre debug de pods, os logs são o primeiro ponto de investigação:

```bash
# Ver logs recentes de todos os pods da API
kubectl logs -n production deployment/nodejs-api --tail=100

# Filtrar apenas erros
kubectl logs -n production deployment/nodejs-api | grep -i error

# Acompanhar logs em tempo real
kubectl logs -n production deployment/nodejs-api --follow
```

Os erros 500 geralmente indicam exceções não tratadas, problemas de conexão com banco de dados, timeouts ou falta de recursos. Os logs devem revelar stack traces ou mensagens de erro específicas.

### Verificar status dos pods

Em seguida, verificaria se os pods estão em estado saudável ou se estão reiniciando constantemente (CrashLoopBackOff):

```bash
# Ver status dos pods
kubectl get pods -n production -l app=nodejs-api

# Descrever pod específico para ver eventos
kubectl describe pod <pod-name> -n production

# Verificar histórico de restarts
kubectl get pods -n production -l app=nodejs-api -o wide
```

Se os pods estiverem reiniciando, isso pode indicar problemas de memória (OOMKilled), falhas nas health checks ou crashes da aplicação.

### Analisar métricas da aplicação

Verificaria o consumo de recursos dos pods para identificar se há problemas de CPU ou memória:

```bash
# Ver métricas de CPU e memória dos pods
kubectl top pods -n production -l app=nodejs-api

# Ver métricas dos nodes
kubectl top nodes
```

### Investigar o banco de dados MySQL

Dado que o MySQL está com CPU e memória altos, conectaria no banco para investigar queries lentas e uso de recursos:

```sql
-- Ver queries em execução
SHOW PROCESSLIST;

-- Identificar queries lentas (mais de 5 segundos)
SELECT * FROM information_schema.PROCESSLIST
WHERE TIME > 5 AND COMMAND != 'Sleep'
ORDER BY TIME DESC;

-- Verificar uso de conexões
SHOW STATUS LIKE 'Threads_connected';
SHOW VARIABLES LIKE 'max_connections';

-- Analisar buffer pool (deve estar > 99%)
SHOW STATUS LIKE 'Innodb_buffer_pool%';
```

### Verificar mudanças no deploy

Compararia as mudanças introduzidas no último deploy para identificar possíveis regressões:

```bash
# Ver histórico de deploys
kubectl rollout history deployment/nodejs-api -n production

# Ver diferenças entre versões
git log --oneline -10
git diff HEAD~1 HEAD

# Verificar se há diferenças em recursos ou configurações
kubectl diff -f k8s/deployment.yaml
```

### Verificar conectividade

Testaria a conectividade entre a aplicação e o banco de dados:

```bash
# Executar shell no pod para testar conexão
kubectl exec -it <pod-name> -n production -- sh

# Dentro do pod, testar conexão com MySQL
nc -zv <mysql-host> 3306
```

## 2. Garantir Disponibilidade no Curto Prazo

Com o serviço degradado, a prioridade é restaurar a disponibilidade o mais rápido possível. Tomaria as seguintes ações imediatas:

### Rollback para versão anterior

Se o problema foi introduzido no último deploy, faria rollback imediato para a versão estável anterior:

```bash
# Rollback para versão anterior
kubectl rollout undo deployment/nodejs-api -n production

# Verificar status do rollback
kubectl rollout status deployment/nodejs-api -n production

# Confirmar que pods estão saudáveis
kubectl get pods -n production -l app=nodejs-api
```

O rollback é a ação mais segura quando um deploy introduz problemas, pois retorna rapidamente para um estado conhecido e estável.

### Escalar horizontalmente a aplicação

Se o problema é de sobrecarga, aumentaria temporariamente o número de réplicas para distribuir a carga:

```bash
# Aumentar réplicas temporariamente
kubectl scale deployment/nodejs-api --replicas=6 -n production

# Verificar que novos pods estão rodando
kubectl get pods -n production -l app=nodejs-api
```

Mais pods ajudam a distribuir o tráfego e podem reduzir a pressão individual em cada instância.

### Otimizar MySQL temporariamente

No banco de dados, tomaria ações para aliviar a carga imediata:

```sql
-- Identificar e matar queries problemáticas
SHOW PROCESSLIST;
KILL <thread_id>;  -- Apenas queries claramente problemáticas

-- Se necessário, aumentar buffer pool temporariamente
SET GLOBAL innodb_buffer_pool_size = 4294967296;  -- 4GB

-- Limpar query cache (se habilitado)
FLUSH QUERY CACHE;
```

### Adicionar rate limiting temporário

Se o problema é sobrecarga de requisições, adicionaria rate limiting temporário no ingress ou load balancer para proteger o serviço:

```yaml
# Configurar rate limit no NGINX Ingress
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  annotations:
    nginx.ingress.kubernetes.io/limit-rps: "100"
```

### Ativar circuit breaker

Se a aplicação suporta circuit breaker, ativaria para evitar que requisições continuem batendo em um serviço degradado, permitindo que ele se recupere.

### Comunicar o incidente

Durante todo o processo, manteria comunicação clara com o time e stakeholders sobre o status do incidente, ações tomadas e ETA para resolução.

## 3. Mudanças de Médio/Longo Prazo

Após resolver o incidente, implementaria melhorias estruturais para prevenir problemas similares no futuro:

### Infraestrutura de banco de dados

**Implementar RDS Proxy ou connection pooling adequado**

Um dos problemas mais comuns que causam alto consumo de CPU/memória no MySQL é o excesso de conexões. Implementaria RDS Proxy (se usando AWS) ou configuraria connection pooling adequado na aplicação:

```javascript
// Connection pool otimizado
const pool = mysql.createPool({
  host: process.env.DB_HOST,
  user: process.env.DB_USER,
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME,
  connectionLimit: 10,  // Limite adequado por instância
  waitForConnections: true,
  queueLimit: 0,
  connectTimeout: 10000
});
```

A fórmula seria: `connectionLimit = max_connections_mysql / numero_pods_aplicacao`

**Configurar Read Replicas**

Para queries de leitura pesadas, implementaria read replicas do MySQL conforme a documentação de otimização MySQL, direcionando reads para a replica:

```javascript
// Pool para writes (master)
const masterPool = mysql.createPool({ host: DB_MASTER_HOST });

// Pool para reads (replica)
const replicaPool = mysql.createPool({ host: DB_REPLICA_HOST });
```

**Otimizar configurações do MySQL**

Ajustaria parâmetros do MySQL baseado nas recomendações de performance:

```sql
-- InnoDB buffer pool (75% da RAM disponível)
innodb_buffer_pool_size = 3GB  -- Para 4GB de RAM

-- Max connections adequado
max_connections = 200

-- Query cache (se MySQL < 8.0)
query_cache_type = 1
query_cache_size = 256M
```

### Otimização de código e queries

**Revisar queries SQL**

Analisaria as queries mais executadas usando Performance Insights ou slow query log, e otimizaria conforme documentação MySQL:

```sql
-- Identificar queries lentas
SELECT * FROM mysql.slow_log
ORDER BY query_time DESC
LIMIT 20;

-- Usar EXPLAIN para otimizar
EXPLAIN SELECT * FROM orders WHERE user_id = 123;

-- Criar índices apropriados
CREATE INDEX idx_user_id ON orders(user_id);
```

**Implementar caching**

Adicionaria Redis para cachear queries frequentes e reduzir carga no MySQL:

```javascript
// Cache de queries com Redis
async function getUser(id) {
  const cacheKey = `user:${id}`;

  // Tentar cache primeiro
  const cached = await redis.get(cacheKey);
  if (cached) return JSON.parse(cached);

  // Se não está em cache, buscar do DB
  const [user] = await pool.query('SELECT * FROM users WHERE id = ?', [id]);

  // Cachear por 1 hora
  await redis.setex(cacheKey, 3600, JSON.stringify(user));

  return user;
}
```

### Observabilidade completa

**Implementar stack de monitoramento**

Instalaria Prometheus, Grafana e sistema de alertas para detectar problemas antes que afetem usuários:

```yaml
# Métricas que monitoraria:
- API error rate (alertar se > 1%)
- API latency p95 (alertar se > 500ms)
- MySQL CPU (alertar se > 80%)
- MySQL connections (alertar se > 90% do max)
- Pod restart count (alertar se > 3 em 15min)
```

**Configurar distributed tracing**

Implementaria Jaeger ou similar para rastrear requisições end-to-end e identificar gargalos:

```javascript
// Instrumentação com OpenTelemetry
const tracer = trace.getTracer('nodejs-api');

app.get('/users/:id', async (req, res) => {
  const span = tracer.startSpan('get_user');
  try {
    const user = await getUser(req.params.id);
    res.json(user);
  } finally {
    span.end();
  }
});
```

**Logs centralizados**

Implementaria ELK Stack ou similar para agregação de logs de todos os pods, facilitando debugging.

### Testes e CI/CD

**Adicionar load testing ao pipeline**

Implementaria testes de carga antes de deploy em produção:

```javascript
// k6 load test
import http from 'k6/http';
import { check } from 'k6';

export let options = {
  stages: [
    { duration: '2m', target: 100 },
    { duration: '5m', target: 100 },
    { duration: '2m', target: 200 },
  ],
  thresholds: {
    'http_req_duration': ['p(95)<500'],
    'http_req_failed': ['rate<0.01'],
  },
};
```

**Implementar canary deployments**

Ao invés de deploy direto em produção, usaria canary deployment para detectar problemas em um subset pequeno de usuários:

```yaml
# Argo Rollouts - Canary
spec:
  strategy:
    canary:
      steps:
      - setWeight: 10
      - pause: {duration: 5m}
      - setWeight: 50
      - pause: {duration: 10m}
      - setWeight: 100
```

**Testes de integração com banco**

Adicionaria testes que validam performance das queries principais:

```javascript
describe('Database Performance', () => {
  it('should query users in less than 100ms', async () => {
    const start = Date.now();
    await getUsers();
    const duration = Date.now() - start;
    expect(duration).toBeLessThan(100);
  });
});
```

### Disaster recovery

**Automatizar backups e recovery**

Configuraria snapshots automáticos do RDS e testaria procedures de recovery regularmente:

```bash
# Snapshot antes de deploy crítico
aws rds create-db-snapshot \
  --db-instance-identifier nodejs-api-prod \
  --db-snapshot-identifier pre-deploy-$(date +%Y%m%d)
```

**Documentar runbooks**

Criaria runbooks documentando procedures para incidentes comuns, incluindo este cenário específico, para acelerar response time de futuros incidentes.

**Simulações de disaster recovery**

Realizaria simulações trimestrais de disaster recovery para garantir que a equipe sabe como responder rapidamente a incidentes.

### Limites e auto-scaling

**Configurar resource limits adequados**

```yaml
resources:
  requests:
    memory: "512Mi"
    cpu: "500m"
  limits:
    memory: "1Gi"
    cpu: "1000m"
```

**HPA baseado em métricas customizadas**

```yaml
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: nodejs-api-hpa
spec:
  minReplicas: 3
  maxReplicas: 20
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
  - type: Pods
    pods:
      metric:
        name: http_requests_per_second
      target:
        type: AverageValue
        averageValue: "1000"
```

Estas mudanças, implementadas de forma gradual e testada, reduziriam significativamente a probabilidade de incidentes similares no futuro, além de melhorar o tempo de detecção e recuperação quando problemas ocorrerem.
