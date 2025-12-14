-- Script de inicialização do database
-- Executado automaticamente na criação do RDS ou container MySQL

-- Configurar timezone
SET time_zone = '-03:00';

-- Criar database (caso não exista)
CREATE DATABASE IF NOT EXISTS myapp
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE myapp;

-- Criar tabela de controle de migrations
CREATE TABLE IF NOT EXISTS schema_migrations (
    id INT AUTO_INCREMENT PRIMARY KEY,
    version VARCHAR(14) NOT NULL UNIQUE COMMENT 'Versão da migration (formato: YYYYMMDDHHMMSS)',
    name VARCHAR(255) NOT NULL COMMENT 'Nome descritivo da migration',
    applied_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP COMMENT 'Quando foi aplicada',
    checksum VARCHAR(64) NULL COMMENT 'Hash MD5 do arquivo de migration',
    INDEX idx_version (version),
    INDEX idx_applied_at (applied_at)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Log de sucesso
SELECT 'Database myapp inicializado com sucesso!' AS status;
