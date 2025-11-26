#include <iostream>
#include <thread>
#include <vector>
#include <queue>
#include <mutex>
#include <condition_variable>
#include <sys/socket.h>
#include <netinet/in.h>
#include <arpa/inet.h>
#include <unistd.h>
#include <cstring>
#include <atomic>

#define LB_PORT 8080
#define BUFFER_SIZE 8192
#define THREAD_POOL_SIZE 4
#define DB_POOL_SIZE 5

std::vector<std::string> backend_servers = {
    "127.0.0.1:8081",
    "127.0.0.1:8082",
    "127.0.0.1:8083"};

std::atomic<int> current_server(0);

struct ClientRequest
{
    int client_socket;
    std::string client_data;
};

std::queue<ClientRequest> request_queue;
std::mutex queue_mutex;
std::condition_variable queue_cv;
std::atomic<bool> running(true);

int connect_to_backend(const std::string &backend)
{
    size_t colon_pos = backend.find(':');
    std::string host = backend.substr(0, colon_pos);
    int port = std::stoi(backend.substr(colon_pos + 1));

    int sock = socket(AF_INET, SOCK_STREAM, 0);
    if (sock < 0)
        return -1;

    struct sockaddr_in server_addr;
    server_addr.sin_family = AF_INET;
    server_addr.sin_port = htons(port);
    inet_pton(AF_INET, host.c_str(), &server_addr.sin_addr);

    if (connect(sock, (struct sockaddr *)&server_addr, sizeof(server_addr)) < 0)
    {
        close(sock);
        return -1;
    }

    return sock;
}

void forward_request(int client_socket, const std::string &data)
{
    int server_idx = current_server.fetch_add(1) % backend_servers.size();
    std::string backend = backend_servers[server_idx];

    int backend_sock = connect_to_backend(backend);
    if (backend_sock < 0)
    {
        std::string error_response = "HTTP/1.1 503 Service Unavailable\r\n\r\n";
        send(client_socket, error_response.c_str(), error_response.length(), 0);
        close(client_socket);
        return;
    }

    // Forward request to backend
    send(backend_sock, data.c_str(), data.length(), 0);

    // Read response from backend
    char buffer[BUFFER_SIZE];
    int bytes_read = recv(backend_sock, buffer, BUFFER_SIZE - 1, 0);

    if (bytes_read > 0)
    {
        send(client_socket, buffer, bytes_read, 0);
    }

    close(backend_sock);
    close(client_socket);
}

void worker_thread()
{
    while (running)
    {
        ClientRequest req;
        {
            std::unique_lock<std::mutex> lock(queue_mutex);
            queue_cv.wait(lock, []
                          { return !request_queue.empty() || !running; });

            if (!running && request_queue.empty())
                break;

            req = request_queue.front();
            request_queue.pop();
        }

        std::cout << "Thread " << std::this_thread::get_id()
                  << " processing request\n";

        forward_request(req.client_socket, req.client_data);
    }
}

int main()
{
    int server_socket = socket(AF_INET, SOCK_STREAM, 0);
    if (server_socket < 0)
    {
        std::cerr << "Failed to create socket\n";
        return 1;
    }

    int opt = 1;
    setsockopt(server_socket, SOL_SOCKET, SO_REUSEADDR, &opt, sizeof(opt));

    struct sockaddr_in address;
    address.sin_family = AF_INET;
    address.sin_addr.s_addr = INADDR_ANY;
    address.sin_port = htons(LB_PORT);

    if (bind(server_socket, (struct sockaddr *)&address, sizeof(address)) < 0)
    {
        std::cerr << "Bind failed\n";
        return 1;
    }

    if (listen(server_socket, 10) < 0)
    {
        std::cerr << "Listen failed\n";
        return 1;
    }

    std::cout << "Load Balancer listening on port " << LB_PORT << "\n";

    // Create worker threads
    std::vector<std::thread> threads;
    for (int i = 0; i < THREAD_POOL_SIZE; i++)
    {
        threads.emplace_back(worker_thread);
    }

    // Accept connections
    while (running)
    {
        struct sockaddr_in client_addr;
        socklen_t client_len = sizeof(client_addr);
        int client_socket = accept(server_socket, (struct sockaddr *)&client_addr, &client_len);

        if (client_socket < 0)
            continue;

        char buffer[BUFFER_SIZE];
        int bytes_read = recv(client_socket, buffer, BUFFER_SIZE - 1, 0);

        if (bytes_read > 0)
        {
            buffer[bytes_read] = '\0';
            ClientRequest req;
            req.client_socket = client_socket;
            req.client_data = std::string(buffer, bytes_read);

            {
                std::lock_guard<std::mutex> lock(queue_mutex);
                request_queue.push(req);
            }
            queue_cv.notify_one();
        }
        else
        {
            close(client_socket);
        }
    }

    running = false;
    queue_cv.notify_all();

    for (auto &t : threads)
    {
        if (t.joinable())
            t.join();
    }

    close(server_socket);
    return 0;
}