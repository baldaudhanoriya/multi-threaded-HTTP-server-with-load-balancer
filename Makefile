# Key-Value Operations
curl -X POST "http://localhost:8081/kv/create?key=name&value=baldau" -d ""
curl -X POST "http://localhost:8081/kv/create?key=name&value=varun" -d ""
curl "http://localhost:8081/kv/read?key=name"
curl -X DELETE "http://localhost:8081/kv/delete?key=name"

# Compute Operations
curl "http://localhost:8081/compute/prime?count=20"
curl "http://localhost:8081/compute/hash?text=baldau_dhanoriya"

# status of server
curl "http://localhost:8081/status"


docker compose logs server1 --tail 20
docker exec kvstore_mysql1 mysql -uroot -proot kvstore_db -e "SELECT * FROM hash_store;" 2>/dev/null


CXX = g++
CXXFLAGS = -std=c++17 -pthread -O2 -Iinclude

all: server load_balancer

server: src/server.cpp
	$(CXX) $(CXXFLAGS) -o server src/server.cpp -lmysqlclient

load_balancer: load_balancer.cpp
	$(CXX) $(CXXFLAGS) -o load_balancer load_balancer.cpp

clean:
	rm -f server load_balancer

.PHONY: all clean