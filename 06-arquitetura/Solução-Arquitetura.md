# Arquitetura de Produção AWS - Aplicação Node.js

## Visão Geral

A arquitetura proposta para a aplicação Node.js em produção na AWS foi desenhada considerando alta disponibilidade, escalabilidade automática, segurança e observabilidade. A solução utiliza serviços gerenciados da AWS para reduzir a complexidade operacional e garantir a resiliência da aplicação.

## Diagrama da Arquitetura

![Arquitetura AWS - Aplicação Node.js](./Arquitetura-desafio-devops-pleno.excalidraw.svg)

## Componentes da Arquitetura

### Camada de Rede

A infraestrutura está distribuída em uma VPC dedicada com sub-redes públicas e privadas em múltiplas zonas de disponibilidade. As sub-redes públicas hospedam o Application Load Balancer e o NAT Gateway. As sub-redes privadas abrigam as instâncias da aplicação e o banco de dados RDS. O NAT Gateway, posicionado na sub-rede pública, permite que recursos nas sub-redes privadas iniciem conexões de saída para a internet para downloads de pacotes e atualizações, sem expor esses recursos a conexões de entrada não solicitadas. Esta segregação garante que os componentes críticos não sejam diretamente acessíveis pela internet, reduzindo a superfície de ataque.

### Balanceamento de Carga

O Application Load Balancer atua como ponto de entrada único para o tráfego HTTP/HTTPS, distribuindo as requisições entre as instâncias da aplicação em diferentes zonas de disponibilidade. O ALB realiza health checks periódicos nas instâncias, removendo automaticamente do pool de distribuição aquelas que falharem nos testes de saúde. O certificado SSL/TLS é gerenciado pelo AWS Certificate Manager, garantindo comunicação segura entre clientes e a aplicação.

### Camada de Aplicação

As instâncias EC2 executando a aplicação Node.js estão organizadas em um Auto Scaling Group, configurado para escalar horizontalmente baseado em métricas de utilização de CPU e número de requisições. O grupo mantém um mínimo de duas instâncias distribuídas em zonas de disponibilidade distintas para garantir alta disponibilidade. As imagens Docker da aplicação são armazenadas no Amazon ECR, permitindo versionamento controlado e deploy consistente. As instâncias utilizam User Data para inicializar automaticamente, baixando a imagem mais recente e iniciando os containers.

### Camada de Dados

O banco de dados MySQL é provisionado através do Amazon RDS em configuração Multi-AZ, garantindo replicação síncrona entre zonas de disponibilidade. O RDS está configurado com backups automáticos diários com retenção de 7 dias, snapshots manuais antes de deploys importantes e janela de manutenção programada. A conexão entre a aplicação e o banco utiliza Security Groups restritos, permitindo apenas tráfego na porta 3306 originado das instâncias da aplicação. As credenciais de acesso ao banco são armazenadas no AWS Secrets Manager e rotacionadas automaticamente.

### Monitoramento e Logs

O Amazon CloudWatch centraliza a coleta de métricas e logs de toda a infraestrutura. As instâncias EC2 enviam logs da aplicação para o CloudWatch Logs através do CloudWatch Agent, permitindo consultas e análises centralizadas. Alarmes são configurados para métricas críticas como alta utilização de CPU, erros de aplicação, latência elevada e falhas no health check. Os alarmes disparam notificações via SNS para o time de operações. O CloudWatch Dashboard oferece visibilidade em tempo real do estado da aplicação e infraestrutura.

### Segurança

A arquitetura implementa o princípio de menor privilégio através de IAM Roles específicas para cada componente. As instâncias EC2 assumem roles que permitem apenas pull de imagens do ECR, escrita de logs no CloudWatch e leitura de secrets no Secrets Manager. Os Security Groups funcionam como firewalls stateful, controlando o tráfego de entrada e saída de cada camada. O WAF pode ser configurado no ALB para proteção contra ataques comuns como SQL injection e XSS. Toda comunicação interna utiliza encryption em trânsito.

## Fluxo de Requisição

Uma requisição do usuário chega ao Route 53, que resolve o DNS para o endereço do Application Load Balancer. O ALB recebe a requisição na porta 443, termina a conexão SSL e distribui para uma das instâncias EC2 disponíveis nas sub-redes privadas. A instância processa a requisição, consultando o banco RDS quando necessário através da rede privada. A resposta percorre o caminho inverso até o usuário. Durante todo o processo, logs são enviados ao CloudWatch e métricas são coletadas para análise e acionamento de alarmes.

## Escalabilidade

O Auto Scaling Group ajusta automaticamente o número de instâncias baseado em políticas de target tracking. Quando a utilização média de CPU ultrapassa 70%, novas instâncias são provisionadas. Quando a carga diminui e a CPU fica abaixo de 30%, instâncias são removidas gradualmente, respeitando o mínimo configurado. O scaling também pode ser agendado para eventos previsíveis, como horários de pico de uso. O banco RDS pode ser escalado verticalmente alterando o tipo de instância ou horizontalmente através de read replicas para distribuir a carga de leitura.

## Disponibilidade

A distribuição Multi-AZ garante que a falha de uma zona de disponibilidade não afete a operação da aplicação. O ALB redireciona automaticamente o tráfego para instâncias em zonas saudáveis. O RDS Multi-AZ promove automaticamente a réplica em caso de falha da instância primária, com RTO típico de 1-2 minutos. Os backups automáticos permitem restauração point-in-time em caso de corrupção de dados ou erro operacional.

## Requisitos Atendidos

- Balanceamento de carga: Application Load Balancer distribuindo tráfego
- Auto scaling: Auto Scaling Group com 2-6 instâncias baseado em métricas
- Monitoramento e logs: CloudWatch com logs, métricas e alarmes configurados
- Banco de dados seguro: RDS Multi-AZ com backups automáticos, encryption e acesso restrito

## Melhorias Futuras

Para ambientes de maior escala ou requisitos específicos, podem ser consideradas melhorias como migração para ECS/EKS para orquestração de containers, implementação de cache com ElastiCache Redis para reduzir carga no banco, uso de CloudFront CDN para distribuição de conteúdo estático, implementação de circuit breakers e retry policies, adoção de observabilidade avançada com X-Ray para tracing distribuído, e automação completa da infraestrutura com Terraform ou CloudFormation.
