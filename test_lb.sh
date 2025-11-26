#!/bin/bash

echo "=========================================="
echo "Load Balancer Test Suite"
echo "=========================================="
echo ""

# Test 1: Status endpoint with concurrent requests
echo "Test 1: Testing /status with 15 concurrent requests"
echo "Expected: Requests distributed across 3 servers"
echo ""
for i in {1..15}; do
    (curl -s "http://localhost:8080/status" | grep -o "Server ID: [0-9]" || echo "Request $i failed") &
done
wait
echo ""

# Test 2: Prime computation
echo "Test 2: Testing /compute/prime with 10 concurrent requests"
echo ""
for i in {1..10}; do
    (curl -s "http://localhost:8080/compute/prime?count=10" > /dev/null && echo "Prime request $i completed") &
done
wait
echo ""

# Test 3: Hash computation
echo "Test 3: Testing /compute/hash"
echo ""
for i in {1..5}; do
    curl -s "http://localhost:8080/compute/hash?text=test$i" &
done
wait
echo ""

# Test 4: KV operations
echo "Test 4: Testing KV operations (create, read, delete)"
echo ""
echo "Creating keys..."
curl -s -X POST "http://localhost:8080/kv/create?key=test1&value=value1" -d ""
curl -s -X POST "http://localhost:8080/kv/create?key=test2&value=value2" -d ""
curl -s -X POST "http://localhost:8080/kv/create?key=test3&value=value3" -d ""
echo ""

echo "Reading keys..."
curl -s "http://localhost:8080/kv/read?key=test1"
curl -s "http://localhost:8080/kv/read?key=test2"
curl -s "http://localhost:8080/kv/read?key=test3"
echo ""

echo "Deleting keys..."
curl -s -X DELETE "http://localhost:8080/kv/delete?key=test1"
curl -s -X DELETE "http://localhost:8080/kv/delete?key=test2"
curl -s -X DELETE "http://localhost:8080/kv/delete?key=test3"
echo ""

# Test 5: Load test
echo "Test 5: Load test - 30 concurrent requests"
echo "This will test the queue system (5 threads per queue)"
echo ""
for i in {1..30}; do
    (curl -s "http://localhost:8080/status" > /dev/null && echo -n ".") &
done
wait
echo ""
echo "Load test completed!"
echo ""

echo "=========================================="
echo "All tests completed!"
echo "=========================================="
