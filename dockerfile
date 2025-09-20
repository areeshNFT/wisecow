# Alternative Dockerfile using Ubuntu base
FROM ubuntu:20.04

# Install dependencies
RUN apt-get update && \
    apt-get install -y \
    cowsay \
    fortune \
    netcat-openbsd \
    bash \
    && rm -rf /var/lib/apt/lists/*

# Create app directory
WORKDIR /app

# Copy the application script
COPY wisecow.sh /app/wisecow.sh

# Make the script executable
RUN chmod +x /app/wisecow.sh

# Create the response file
RUN touch /app/response && chmod 666 /app/response

# Expose the port
EXPOSE 4499

# Start the application
CMD ["/app/wisecow.sh"]