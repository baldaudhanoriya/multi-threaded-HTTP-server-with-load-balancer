-- Initialize KV Store Database Schema

-- Create KV Pairs Table with versioning and replication support
CREATE TABLE IF NOT EXISTS kv_pairs (
    kv_key VARCHAR(255) PRIMARY KEY,
    kv_value TEXT NOT NULL,
    version BIGINT DEFAULT 1,
    server_id TINYINT NOT NULL,
    is_replica BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP(6) DEFAULT CURRENT_TIMESTAMP(6) ON UPDATE CURRENT_TIMESTAMP(6),
    INDEX idx_updated (updated_at),
    INDEX idx_server (server_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create Hash Store Table
CREATE TABLE IF NOT EXISTS hash_store (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    text_prefix VARCHAR(255) NOT NULL,
    text_hash CHAR(32) NOT NULL,
    text TEXT NOT NULL,
    hash_value BIGINT NOT NULL,
    server_id TINYINT NOT NULL,
    is_replica BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    UNIQUE KEY unique_hash (text_prefix, text_hash),
    INDEX idx_hash (text_hash),
    INDEX idx_server (server_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- Create indexes for better query performance
CREATE INDEX idx_kv_version ON kv_pairs(kv_key, version);
CREATE INDEX idx_hash_prefix ON hash_store(text_prefix);
