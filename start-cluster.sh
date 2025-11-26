#!/bin/bash

echo "========================================="
echo "  KV Store Cluster - Docker Setup"
echo "========================================="
echo ""

# Check if docker is installed
if ! command -v docker &> /dev/null; then
    echo "Error: Docker is not installed"
    exit 1
fi

# Check if docker compose is available (V2 plugin or V1 standalone)
if docker compose version &> /dev/null; then
    DOCKER_COMPOSE="docker compose"
elif command -v docker-compose &> /dev/null; then
    DOCKER_COMPOSE="docker-compose"
else
    echo "Error: docker compose is not installed"
    echo "Install with: sudo apt-get install docker-compose-plugin"
    exit 1
fi

echo "Using: $DOCKER_COMPOSE"
echo ""

# Stop any existing containers
echo "Stopping existing containers..."
$DOCKER_COMPOSE down

# Build images
echo ""
echo "Building Docker images..."
$DOCKER_COMPOSE build

# Start services
echo ""
echo "Starting services..."
$DOCKER_COMPOSE up -d

# Wait for services to be healthy
echo ""
echo "Waiting for services to be ready..."
sleep 10

# Check health
echo ""
echo "Checking service health..."
$DOCKER_COMPOSE ps

# Test connectivity
echo ""
echo "Testing server connectivity..."
echo ""

# Test Server 1
echo -n "Server 1 (port 8081): "
if curl -s http://localhost:8081/status > /dev/null 2>&1; then
    echo "✓ OK"
else
    echo "✗ FAILED"
fi

# Test Server 2
echo -n "Server 2 (port 8082): "
if curl -s http://localhost:8082/status > /dev/null 2>&1; then
    echo "✓ OK"
else
    echo "✗ FAILED"
fi

# Test Server 3
echo -n "Server 3 (port 8083): "
if curl -s http://localhost:8083/status > /dev/null 2>&1; then
    echo "✓ OK"
else
    echo "✗ FAILED"
fi

echo ""
echo "========================================="
echo "  Cluster Started Successfully!"
echo "========================================="
echo ""
echo "Services:"
echo "  MySQL 1:  localhost:33061"
echo "  MySQL 2:  localhost:33062"
echo "  MySQL 3:  localhost:33063"
echo ""
echo "  Server 1: http://localhost:8081"
echo "  Server 2: http://localhost:8082"
echo "  Server 3: http://localhost:8083"
echo ""
echo "Commands:"
echo "  View logs:         $DOCKER_COMPOSE logs -f"
echo "  View server logs:  $DOCKER_COMPOSE logs -f server1"
echo "  Stop cluster:      $DOCKER_COMPOSE down"
echo "  Restart:           $DOCKER_COMPOSE restart"
echo ""
echo "Test commands:"
echo "  curl http://localhost:8081/status"
echo "  curl -X POST http://localhost:8081/kv/create -d 'key=test&value=hello'"
echo "  curl http://localhost:8081/kv/read?key=test"
echo ""
