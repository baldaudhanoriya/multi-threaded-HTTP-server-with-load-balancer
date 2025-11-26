#!/bin/bash

echo "=========================================="
echo "Starting Multi-Threaded Load Balancer Setup"
echo "=========================================="
echo ""

echo "Step 1: Starting backend servers with Docker Compose..."
docker compose up -d

echo ""
echo "Step 2: Waiting for servers to be ready..."
sleep 8

echo ""
echo "Step 3: Compiling load balancer..."
make load_balancer

if [ $? -ne 0 ]; then
    echo "Error: Failed to compile load balancer"
    exit 1
fi

echo ""
echo "Step 4: Testing backend servers..."
for port in 8081 8082 8083; do
    echo -n "  Testing server on port $port... "
    if curl -s "http://localhost:$port/status" > /dev/null 2>&1; then
        echo "✓ OK"
    else
        echo "✗ FAILED"
    fi
done

echo ""
echo "=========================================="
echo "Starting Load Balancer on port 8080"
echo "Architecture:"
echo "  - 1 Dispatcher thread (routes requests)"
echo "  - 3 Backend server queues"
echo "  - 5 Worker threads per queue (15 total)"
echo "  - Each backend: 4 threads, 5 DB connections"
echo "=========================================="
echo ""

./load_balancer
