#!/bin/bash

echo "========================================="
echo "  Testing KV Store Cluster"
echo "========================================="
echo ""

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Test counter
PASSED=0
FAILED=0

# Test function
test_endpoint() {
    local description=$1
    local url=$2
    local expected_code=$3
    
    echo -n "Testing: $description... "
    response=$(curl -s -w "%{http_code}" -o /tmp/test_response "$url")
    
    if [ "$response" -eq "$expected_code" ]; then
        echo -e "${GREEN}✓ PASSED${NC}"
        ((PASSED++))
    else
        echo -e "${RED}✗ FAILED (got $response, expected $expected_code)${NC}"
        ((FAILED++))
    fi
}

# Test function with POST
test_post() {
    local description=$1
    local url=$2
    local data=$3
    local expected_code=$4
    
    echo -n "Testing: $description... "
    response=$(curl -s -w "%{http_code}" -o /tmp/test_response -X POST -d "$data" "$url")
    
    if [ "$response" -eq "$expected_code" ]; then
        echo -e "${GREEN}✓ PASSED${NC}"
        ((PASSED++))
    else
        echo -e "${RED}✗ FAILED (got $response, expected $expected_code)${NC}"
        ((FAILED++))
    fi
}

echo "=== Phase 1: Server Health Checks ==="
test_endpoint "Server 1 status" "http://localhost:8081/status" 200
test_endpoint "Server 2 status" "http://localhost:8082/status" 200
test_endpoint "Server 3 status" "http://localhost:8083/status" 200
echo ""

echo "=== Phase 2: Write Operations ==="
test_post "Write to Server 1" "http://localhost:8081/kv/create" "key=test1&value=hello_from_s1" 200
test_post "Write to Server 2" "http://localhost:8082/kv/create" "key=test2&value=hello_from_s2" 200
test_post "Write to Server 3" "http://localhost:8083/kv/create" "key=test3&value=hello_from_s3" 200
echo ""

echo "=== Phase 3: Read Operations ==="
test_endpoint "Read from Server 1" "http://localhost:8081/kv/read?key=test1" 200
test_endpoint "Read from Server 2" "http://localhost:8082/kv/read?key=test2" 200
test_endpoint "Read from Server 3" "http://localhost:8083/kv/read?key=test3" 200
echo ""

echo "=== Phase 4: Cross-Server Reads (Data Isolation Test) ==="
echo "Testing if each server has isolated data..."
test_endpoint "Server 1 reading test2 (should fail)" "http://localhost:8081/kv/read?key=test2" 404
test_endpoint "Server 2 reading test3 (should fail)" "http://localhost:8082/kv/read?key=test3" 404
test_endpoint "Server 3 reading test1 (should fail)" "http://localhost:8083/kv/read?key=test1" 404
echo ""

echo "=== Phase 5: Hash Computation ==="
test_endpoint "Server 1 hash computation" "http://localhost:8081/compute/hash?text=hello" 200
test_endpoint "Server 2 hash computation" "http://localhost:8082/compute/hash?text=world" 200
test_endpoint "Server 3 hash computation" "http://localhost:8083/compute/hash?text=test" 200
echo ""

echo "=== Phase 6: Prime Computation ==="
test_endpoint "Server 1 prime computation" "http://localhost:8081/compute/prime?n=100" 200
test_endpoint "Server 2 prime computation" "http://localhost:8082/compute/prime?n=50" 200
test_endpoint "Server 3 prime computation" "http://localhost:8083/compute/prime?n=75" 200
echo ""

echo "=== Phase 7: Error Handling ==="
test_endpoint "Invalid endpoint" "http://localhost:8081/invalid" 404
test_endpoint "Missing key parameter" "http://localhost:8081/kv/read" 400
test_post "Empty key" "http://localhost:8081/kv/create" "key=&value=test" 400
echo ""

echo "========================================="
echo "  Test Results"
echo "========================================="
echo -e "${GREEN}Passed: $PASSED${NC}"
echo -e "${RED}Failed: $FAILED${NC}"
echo ""

if [ $FAILED -eq 0 ]; then
    echo -e "${GREEN}All tests passed! ✓${NC}"
    exit 0
else
    echo -e "${RED}Some tests failed! ✗${NC}"
    exit 1
fi
