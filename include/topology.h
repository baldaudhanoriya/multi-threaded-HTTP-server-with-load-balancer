#ifndef TOPOLOGY_H
#define TOPOLOGY_H

#include <vector>
#include <string>
#include <cstdint>
#include <stdexcept>
#include <algorithm>

struct ServerInfo
{
    int id;
    std::string host;
    int http_port;
    int db_port;
    std::vector<uint32_t> vnodes; // Virtual node tokens for consistent hashing
};

class Topology
{
public:
    static std::vector<ServerInfo> servers;

    // Get replica server ID (next server in ring)
    static int get_replica_server(int primary_id)
    {
        return (primary_id % 3) + 1; // 1→2, 2→3, 3→1
    }

    // Get server info by ID
    static ServerInfo &get_server(int id)
    {
        if (id < 1 || id > 3)
        {
            throw std::runtime_error("Invalid server ID: " + std::to_string(id));
        }
        return servers[id - 1];
    }

    // Get all virtual nodes sorted by token
    static std::vector<std::pair<uint32_t, int>> get_vnode_ring()
    {
        std::vector<std::pair<uint32_t, int>> ring;
        for (const auto &server : servers)
        {
            for (uint32_t token : server.vnodes)
            {
                ring.push_back({token, server.id});
            }
        }
        // Sort by token value
        std::sort(ring.begin(), ring.end());
        return ring;
    }

    // Find which server owns a key based on hash
    static int get_primary_server(uint32_t hash_value)
    {
        auto ring = get_vnode_ring();

        // Find first token >= hash_value (clockwise walk)
        for (const auto &[token, server_id] : ring)
        {
            if (hash_value <= token)
            {
                return server_id;
            }
        }

        // Wrap around to first server
        return ring[0].second;
    }
};

// Initialize server topology
// Virtual nodes distributed evenly across hash space (2^32)
// Each server gets 3 vnodes for better load distribution
std::vector<ServerInfo> Topology::servers = {
    {
        1,
        "172.20.0.21", // server1 container IP
        8080,
        3306,
        {0, 1431655765, 2863311530} // 0°, 120°, 240° (in 2^32 space)
    },
    {
        2,
        "172.20.0.22", // server2 container IP
        8080,
        3306,
        {477218588, 1908874353, 3340530118} // 40°, 160°, 280°
    },
    {
        3,
        "172.20.0.23", // server3 container IP
        8080,
        3306,
        {954437177, 2386092942, 3817748707} // 80°, 200°, 320°
    }};

#endif // TOPOLOGY_H
