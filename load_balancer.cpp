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
#define THREADS_PER_QUEUE 5
#define NUM_BACKEND_SERVERS 3

std::vector<std::string> backend_servers = {
    "127.0.0.1:8081",
    "127.0.0.1:8082",
    "127.0.0.1:8083"};

std::atomic<int> current_server(0);
std::atomic<bool> running(true);

struct ClientRequest
{
    int client_socket;
    std::string client_data;
};

// One queue per backend server
struct ServerQueue
{
    std::queue<ClientRequest> queue;
    std::mutex mutex;
    std::condition_variable cv;
};

ServerQueue server_queues[NUM_BACKEND_SERVERS];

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

void forward_request(int client_socket, const std::string &data, const std::string &backend)
{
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

// Worker thread for a specific backend server queue
void worker_thread(int server_id)
{
    ServerQueue &sq = server_queues[server_id];
    std::string backend = backend_servers[server_id];

    std::cout << "Worker thread " << std::this_thread::get_id()
              << " started for server " << server_id << " (" << backend << ")\n";

    while (running)
    {
        ClientRequest req;
        {
            std::unique_lock<std::mutex> lock(sq.mutex);
            sq.cv.wait(lock, [&sq]
                       { return !sq.queue.empty() || !running; });

            if (!running && sq.queue.empty())
                break;

            req = sq.queue.front();
            sq.queue.pop();
        }

        std::cout << "Thread " << std::this_thread::get_id()
                  << " forwarding request to server " << server_id << "\n";

        forward_request(req.client_socket, req.client_data, backend);
    }

    std::cout << "Worker thread " << std::this_thread::get_id()
              << " stopped for server " << server_id << "\n";
}

// Dispatcher thread - decides which server and enqueues to appropriate queue
void dispatcher_thread(int server_socket)
{
    std::cout << "Dispatcher thread " << std::this_thread::get_id() << " started\n";

    while (running)
    {
        struct sockaddr_in client_addr;
        socklen_t client_len = sizeof(client_addr);
        int client_socket = accept(server_socket, (struct sockaddr *)&client_addr, &client_len);

        if (client_socket < 0)
        {
            if (running)
                continue;
            else
                break;
        }

        char buffer[BUFFER_SIZE];
        int bytes_read = recv(client_socket, buffer, BUFFER_SIZE - 1, 0);

        if (bytes_read > 0)
        {
            buffer[bytes_read] = '\0';

            // Round-robin selection of backend server
            int server_id = current_server.fetch_add(1) % NUM_BACKEND_SERVERS;

            ClientRequest req;
            req.client_socket = client_socket;
            req.client_data = std::string(buffer, bytes_read);

            std::cout << "Dispatcher: Routing request to queue " << server_id << "\n";

            // Enqueue to selected server's queue
            {
                std::lock_guard<std::mutex> lock(server_queues[server_id].mutex);
                server_queues[server_id].queue.push(req);
            }
            server_queues[server_id].cv.notify_one();
        }
        else
        {
            close(client_socket);
        }
    }

    std::cout << "Dispatcher thread stopped\n";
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

    if (listen(server_socket, 50) < 0)
    {
        std::cerr << "Listen failed\n";
        return 1;
    }

    std::cout << "Load Balancer listening on port " << LB_PORT << "\n";
    std::cout << "Configuration:\n";
    std::cout << "  - 1 Dispatcher thread\n";
    std::cout << "  - " << NUM_BACKEND_SERVERS << " Backend servers\n";
    std::cout << "  - " << THREADS_PER_QUEUE << " worker threads per server queue\n";
    std::cout << "  - Total worker threads: " << (NUM_BACKEND_SERVERS * THREADS_PER_QUEUE) << "\n";

    // Create worker threads for each backend server queue
    std::vector<std::thread> worker_threads;
    for (int server_id = 0; server_id < NUM_BACKEND_SERVERS; server_id++)
    {
        for (int i = 0; i < THREADS_PER_QUEUE; i++)
        {
            worker_threads.emplace_back(worker_thread, server_id);
        }
    }

    // Create dispatcher thread
    std::thread dispatcher(dispatcher_thread, server_socket);

    // Wait for shutdown signal (Ctrl+C)
    std::cout << "Press Ctrl+C to stop...\n";
    dispatcher.join();

    // Cleanup
    running = false;

    // Wake up all worker threads
    for (int i = 0; i < NUM_BACKEND_SERVERS; i++)
    {
        server_queues[i].cv.notify_all();
    }

    for (auto &t : worker_threads)
    {
        if (t.joinable())
            t.join();
    }

    close(server_socket);
    std::cout << "Load Balancer stopped\n";
    return 0;
}
