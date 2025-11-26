# KV Store Distributed Cluster - Docker Setup

This setup runs a distributed KV store with:

- **3 MySQL databases** (ports 3306, 3307, 3308)
- **3 HTTP servers** (ports 8081, 8082, 8083)
- **Consistent hash ring** with 3 virtual nodes per server

## Quick Start

### Windows:

```cmd
start-cluster.bat
```

### Linux/Mac:

```bash
chmod +x start-cluster.sh
./start-cluster.sh
```

### Manual Start:

```bash
docker-compose up -d
```

## Architecture

```
Server 1 (172.20.0.21:8081) → MySQL 1 (172.20.0.11:3306)
Server 2 (172.20.0.22:8082) → MySQL 2 (172.20.0.12:3306)
Server 3 (172.20.0.23:8083) → MySQL 3 (172.20.0.13:3306)
```

### Consistent Hash Ring:

- Server 1: Tokens [0, 1431655765, 2863311530]
- Server 2: Tokens [477218588, 1908874353, 3340530118]
- Server 3: Tokens [954437177, 2386092942, 3817748707]

### Replication:

- Server 1 → Replica: Server 2
- Server 2 → Replica: Server 3
- Server 3 → Replica: Server 1

## Testing

### Check Status:

```bash
curl http://localhost:8081/status
curl http://localhost:8082/status
curl http://localhost:8083/status
```

### Write Data:

```bash
# Write to Server 1
curl -X POST http://localhost:8081/kv/create -d "key=test1&value=hello"

# Write to Server 2
curl -X POST http://localhost:8082/kv/create -d "key=test2&value=world"

# Write to Server 3
curl -X POST http://localhost:8083/kv/create -d "key=test3&value=foo"
```

### Read Data:

```bash
curl http://localhost:8081/kv/read?key=test1
curl http://localhost:8082/kv/read?key=test2
curl http://localhost:8083/kv/read?key=test3
```

### Verify Data in Databases:

```bash
# Connect to MySQL 1
docker exec -it kvstore_mysql1 mysql -uroot -proot kvstore_db -e "SELECT * FROM kv_pairs;"

# Connect to MySQL 2
docker exec -it kvstore_mysql2 mysql -uroot -proot kvstore_db -e "SELECT * FROM kv_pairs;"

# Connect to MySQL 3
docker exec -it kvstore_mysql3 mysql -uroot -proot kvstore_db -e "SELECT * FROM kv_pairs;"
```

## Management Commands

### View Logs:

```bash
# All services
docker-compose logs -f

# Specific server
docker-compose logs -f server1
docker-compose logs -f server2
docker-compose logs -f server3

# Specific database
docker-compose logs -f mysql1
```

### Stop Cluster:

```bash
docker-compose down
```

### Stop and Remove Volumes:

```bash
docker-compose down -v
```

### Restart Services:

```bash
# Restart all
docker-compose restart

# Restart specific service
docker-compose restart server1
docker-compose restart mysql1
```

### Scale Testing:

```bash
# Simulate server failure
docker-compose stop server1

# Verify other servers still work
curl http://localhost:8082/status
curl http://localhost:8083/status

# Restart failed server
docker-compose start server1
```

## Monitoring

### Resource Usage:

```bash
docker stats
```

### Network Inspection:

```bash
docker network inspect multi_threaded-http-server_kvstore_network
```

### Container Status:

```bash
docker-compose ps
```

## Troubleshooting

### Container won't start:

```bash
# Check logs
docker-compose logs server1

# Check if port is already in use
netstat -ano | findstr :8081
```

### Database connection errors:

```bash
# Test DB connectivity
docker exec -it kvstore_server1 mysql -h mysql1 -uroot -proot -e "SELECT 1;"
```

### Rebuild after code changes:

```bash
docker-compose down
docker-compose build --no-cache
docker-compose up -d
```

## Configuration

Environment variables in `docker-compose.yml`:

- `SERVER_ID`: Server identifier (1, 2, or 3)
- `DB_HOST`: MySQL hostname
- `DB_PORT`: MySQL port (internal, always 3306)
- `DB_USER`: Database user
- `DB_PASS`: Database password
- `DB_NAME`: Database name
- `HTTP_PORT`: HTTP server port (internal, always 8080)

## Network Configuration

All services are on the same Docker network (`kvstore_network`):

- Subnet: 172.20.0.0/16
- MySQL 1: 172.20.0.11
- MySQL 2: 172.20.0.12
- MySQL 3: 172.20.0.13
- Server 1: 172.20.0.21
- Server 2: 172.20.0.22
- Server 3: 172.20.0.23

## Next Steps

After verifying the cluster works:

1. Add load balancer/router for consistent hashing
2. Implement server-to-server replication
3. Add health checks and automatic failover
4. Implement monitoring dashboard
