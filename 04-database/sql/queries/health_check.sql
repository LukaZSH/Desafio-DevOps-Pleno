-- Query: health_check
-- Descrição: Verificações de saúde do database
-- Uso: Executar periodicamente para monitoramento

USE myapp;

-- 1. Verificar conexão
SELECT 'Database connection OK' AS status, NOW() AS timestamp;

-- 2. Verificar versão do MySQL
SELECT VERSION() AS mysql_version;

-- 3. Verificar uptime
SHOW GLOBAL STATUS LIKE 'Uptime';

-- 4. Verificar conexões ativas
SHOW PROCESSLIST;

-- 5. Contagem de conexões por estado
SELECT
    DB as database_name,
    COMMAND as command_type,
    COUNT(*) as connection_count
FROM information_schema.PROCESSLIST
GROUP BY DB, COMMAND
ORDER BY connection_count DESC;

-- 6. Verificar tamanho do database
SELECT
    table_schema AS 'Database',
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)'
FROM information_schema.tables
WHERE table_schema = 'myapp'
GROUP BY table_schema;

-- 7. Verificar tamanho de cada tabela
SELECT
    table_name AS 'Table',
    ROUND(((data_length + index_length) / 1024 / 1024), 2) AS 'Size (MB)',
    table_rows AS 'Rows'
FROM information_schema.tables
WHERE table_schema = 'myapp'
ORDER BY (data_length + index_length) DESC;

-- 8. Verificar últimas migrations aplicadas
SELECT
    version,
    name,
    applied_at
FROM schema_migrations
ORDER BY applied_at DESC
LIMIT 5;

-- 9. Contagem de registros por tabela
SELECT 'users' AS table_name, COUNT(*) AS record_count FROM users
UNION ALL
SELECT 'products', COUNT(*) FROM products
UNION ALL
SELECT 'orders', COUNT(*) FROM orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL
SELECT 'audit_logs', COUNT(*) FROM audit_logs;

-- 10. Verificar variáveis importantes
SHOW VARIABLES WHERE Variable_name IN (
    'max_connections',
    'innodb_buffer_pool_size',
    'slow_query_log',
    'long_query_time',
    'character_set_server',
    'collation_server',
    'time_zone'
);
