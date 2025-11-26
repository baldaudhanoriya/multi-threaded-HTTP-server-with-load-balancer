# Load Balancer Implementation

## Architecture

```
Client Request → Load Balancer (Port 8080)
                      ↓
                 Dispatcher Thread
                 (Round-robin routing)
                      ↓
      ┌───────────────┼───────────────┐
      ↓               ↓               ↓
   Queue 1         Queue 2         Queue 3
   (5 threads)     (5 threads)     (5 threads)
      ↓               ↓               ↓
   Server 1        Server 2        Server 3
   (Port 8081)     (Port 8082)     (Port 8083)
   4 threads       4 threads       4 threads
   5 DB conns      5 DB conns      5 DB conns
```

## Thread Architecture

### Load Balancer (16 threads total)

- **1 Dispatcher Thread**: Accepts incoming connections and routes to appropriate queue
- **3 Server Queues**: One dedicated queue per backend server
- **5 Worker Threads per Queue**: 15 total workers forwarding requests to backend servers

### Backend Servers (each)

- **4 Worker Threads**: Process requests (5th request waits)
- **5 Database Connections**: In connection pool

## Setup Instructions

### 1. Start Backend Servers

```bash
docker compose up -d
```

Wait for servers to initialize (~8 seconds).

### 2. Compile and Run Load Balancer

```bash
# Make scripts executable
chmod +x run_lb.sh test_lb.sh

# Run load balancer
./run_lb.sh
```

Or manually:

```bash
make load_balancer
./load_balancer
```

## Testing

### Quick Test

```bash
curl "http://localhost:8080/status"
```

### Comprehensive Test Suite

```bash
./test_lb.sh
```

### Manual Testing

**Status Check:**

```bash
curl "http://localhost:8080/status"
```

**Prime Computation:**

```bash
curl "http://localhost:8080/compute/prime?count=20"
```

**Hash Computation:**

```bash
curl "http://localhost:8080/compute/hash?text=baldau_dhanoriya"
```

**KV Operations:**

```bash
# Create
curl -X POST "http://localhost:8080/kv/create?key=name&value=baldau" -d ""

# Read
curl "http://localhost:8080/kv/read?key=name"

# Delete
curl -X DELETE "http://localhost:8080/kv/delete?key=name"
```

### Load Testing

```bash
# 30 concurrent requests
for i in {1..30}; do
    curl "http://localhost:8080/status" &
done
wait
```

## How It Works

1. **Client** sends HTTP request to Load Balancer (port 8080)
2. **Dispatcher thread** accepts connection and reads request
3. **Round-robin routing** selects next backend server (0 → 1 → 2 → 0...)
4. Request is **enqueued** to selected server's queue
5. One of **5 worker threads** picks up request from queue
6. Worker thread **forwards request** to backend server
7. Backend server **processes** with one of its 4 threads (5th waits if all busy)
8. **Response** sent back through worker → dispatcher → client

## Configuration

### Load Balancer (`load_balancer.cpp`)

- `LB_PORT`: 8080
- `THREADS_PER_QUEUE`: 5
- `NUM_BACKEND_SERVERS`: 3

### Backend Servers (`config.h`)

- `THREADS`: 4
- `DB_POOL`: 5

### Docker Compose

- Server ports: 8081, 8082, 8083
- MySQL port: 3306

## Monitoring

### Check Load Balancer Logs

The load balancer prints which thread is processing each request and to which server it's being routed.

### Check Backend Server Logs

```bash
docker compose logs server1 --tail 20
docker compose logs server2 --tail 20
docker compose logs server3 --tail 20
```

### Check Database

```bash
docker exec kvstore_mysql1 mysql -uroot -proot kvstore_db -e "SELECT * FROM kv_store;"
docker exec kvstore_mysql1 mysql -uroot -proot kvstore_db -e "SELECT * FROM hash_store;"
```

## Stopping

```bash
# Stop load balancer: Ctrl+C

# Stop backend servers
docker compose down
```

## Notes

- Each backend server can handle **max 4 concurrent requests** (4 threads)
- With 5 worker threads per queue, when all 4 server threads are busy, **1 request waits**
- Round-robin ensures **even distribution** across all 3 backend servers
- Queue system provides **buffering** during high load periods
