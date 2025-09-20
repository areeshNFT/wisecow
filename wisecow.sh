#!/usr/bin/env bash

SRVPORT=4499
RSPFILE=/app/response

# Clean up any existing response file
rm -f $RSPFILE

get_api() {
    read line
    echo $line
}

handleRequest() {
    # Process the request
    get_api
    
    # Get a fortune message
    fortune_msg=$(/usr/games/fortune 2>/dev/null || echo "No wisdom available!")
    
    # Pass through cowsay
    cow_output=$(echo "$fortune_msg" | /usr/games/cowsay 2>/dev/null || echo "$fortune_msg")
    
    # Create HTTP response
    cat <<EOF > $RSPFILE
HTTP/1.1 200 OK
Content-Type: text/html

<pre>$cow_output</pre>
EOF
}

prerequisites() {
    # Check if commands exist with full paths
    if [ ! -f "/usr/games/cowsay" ] || [ ! -f "/usr/games/fortune" ]; then
        echo "Install prerequisites: cowsay and fortune"
        echo "Found files:"
        find /usr -name "*cowsay*" 2>/dev/null || echo "No cowsay found"
        find /usr -name "*fortune*" 2>/dev/null || echo "No fortune found"
        exit 1
    fi
    echo "Prerequisites found:"
    ls -la /usr/games/cowsay
    ls -la /usr/games/fortune
}

main() {
    prerequisites
    echo "Wisdom served on port=$SRVPORT..."
    
    # Create named pipe
    mkfifo $RSPFILE
    
    # Clean up on exit
    trap 'rm -f $RSPFILE; exit' INT TERM EXIT

    while true; do
        rm -f $RSPFILE
        mkfifo $RSPFILE
        cat $RSPFILE | nc -l -p $SRVPORT -w 1 | handleRequest
        sleep 0.01
    done
}

main "$@"