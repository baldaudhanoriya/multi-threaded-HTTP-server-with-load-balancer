FROM ubuntu:22.04

# Install dependencies
RUN apt-get update && apt-get install -y \
    build-essential \
    cmake \
    libmysqlclient-dev \
    mysql-client \
    && rm -rf /var/lib/apt/lists/*

# Set working directory
WORKDIR /app

# Copy source files
COPY . .

# Build the application
RUN mkdir -p build && cd build && \
    cmake .. && \
    make

# Expose HTTP port
EXPOSE 8080

# Run the server
CMD ["sh", "-c", "./build/kv-server"]
