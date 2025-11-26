#ifndef CONFIG_H
#define CONFIG_H

#include <string>
#include <cstdlib>

// Helper function to get environment variable with default
inline std::string getenv_or(const char *name, const std::string &default_value)
{
    const char *val = std::getenv(name);
    return val ? std::string(val) : default_value;
}

inline int getenv_or_int(const char *name, int default_value)
{
    const char *val = std::getenv(name);
    return val ? std::atoi(val) : default_value;
}

// Configuration namespace - supports environment variables for Docker
namespace Config
{
    // Server config
    const std::string HOST = getenv_or("HOST", "0.0.0.0");
    const int PORT = getenv_or_int("HTTP_PORT", 8080);
    const int THREADS = getenv_or_int("THREADS", 4); // Changed from 8 to 4

    // Server ID for distributed setup (1, 2, or 3)
    const int SERVER_ID = getenv_or_int("SERVER_ID", 1);

    // Database config
    const std::string DB_HOST = getenv_or("DB_HOST", "localhost");
    const int DB_PORT = getenv_or_int("DB_PORT", 3306);
    const std::string DB_USER = getenv_or("DB_USER", "root");
    const std::string DB_PASS = getenv_or("DB_PASS", "");
    const std::string DB_NAME = getenv_or("DB_NAME", "kvstore_db");
    const int DB_POOL = getenv_or_int("DB_POOL", 5); // Changed from 10 to 5

    // Cache config
    const int CACHE_SIZE = getenv_or_int("CACHE_SIZE", 1000);
    const int HASH_CACHE_SIZE = getenv_or_int("HASH_CACHE_SIZE", 500);
}

#endif
