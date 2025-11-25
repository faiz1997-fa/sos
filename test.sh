#!/data/data/com.termux/files/usr/bin/bash

##############################################
# Termux Payload Tester for Android
# Optimized for Termux environment
##############################################

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BLUE='\033[0;34m'
NC='\033[0m'

# Termux paths
TERMUX_HOME="$HOME"
OUTPUT_DIR="$TERMUX_HOME/payloads"
mkdir -p "$OUTPUT_DIR"

# Server Configuration
SERVER_IP="103.172.116.169"
SERVER_HOSTNAME="melbi2.scriptwill.web.id"
SSH_USER="trial69Z408X"
SSH_PASS="1"

clear
echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  Termux Payload Tester${NC}"
echo -e "${GREEN}  for Android${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""

# Check if running in Termux
if [ ! -d "/data/data/com.termux" ]; then
    echo -e "${YELLOW}Warning: Not running in Termux${NC}"
    echo -e "${YELLOW}This script is optimized for Termux on Android${NC}"
    echo ""
fi

# Function: Install Termux packages
install_termux_packages() {
    echo -e "${BLUE}[1/7] Installing Termux packages...${NC}"
    
    # Update package list
    echo -e "${CYAN}Updating package list...${NC}"
    pkg update -y 2>/dev/null
    
    # Required packages for Termux
    PACKAGES=("curl" "openssh" "dnsutils" "termux-api" "jq" "grep" "sed")
    
    for package in "${PACKAGES[@]}"; do
        if ! command -v "$package" &>/dev/null && ! pkg list-installed | grep -q "^$package"; then
            echo -e "${YELLOW}Installing $package...${NC}"
            pkg install -y "$package" 2>/dev/null
        fi
    done
    
    echo -e "${GREEN}✓ Packages ready${NC}"
    echo ""
}

# Function: Detect Android network
detect_android_network() {
    echo -e "${BLUE}[2/7] Detecting Android Network...${NC}"
    
    # Get network info using Termux API if available
    if command -v termux-wifi-connectioninfo &>/dev/null; then
        WIFI_INFO=$(termux-wifi-connectioninfo 2>/dev/null)
        if [ -n "$WIFI_INFO" ]; then
            SSID=$(echo "$WIFI_INFO" | grep -o '"ssid":"[^"]*"' | cut -d'"' -f4)
            echo -e "${YELLOW}WiFi SSID: ${GREEN}${SSID}${NC}"
        fi
    fi
    
    # Get public IP
    PUBLIC_IP=$(curl -s -m 5 ifconfig.me 2>/dev/null || curl -s -m 5 icanhazip.com 2>/dev/null || echo "Unknown")
    
    # Get ISP info
    ISP_INFO=$(curl -s -m 5 "http://ip-api.com/json/${PUBLIC_IP}" 2>/dev/null)
    
    if [ -n "$ISP_INFO" ]; then
        COUNTRY=$(echo "$ISP_INFO" | grep -o '"country":"[^"]*"' | cut -d'"' -f4)
        ISP=$(echo "$ISP_INFO" | grep -o '"isp":"[^"]*"' | cut -d'"' -f4)
        CARRIER=$(echo "$ISP_INFO" | grep -o '"org":"[^"]*"' | cut -d'"' -f4)
        CITY=$(echo "$ISP_INFO" | grep -o '"city":"[^"]*"' | cut -d'"' -f4)
    fi
    
    echo -e "${YELLOW}Network Info:${NC}"
    echo -e "  Public IP: ${GREEN}${PUBLIC_IP}${NC}"
    echo -e "  Country: ${GREEN}${COUNTRY:-Unknown}${NC}"
    echo -e "  ISP: ${GREEN}${ISP:-Unknown}${NC}"
    echo -e "  Carrier: ${GREEN}${CARRIER:-Unknown}${NC}"
    echo -e "  City: ${GREEN}${CITY:-Unknown}${NC}"
    echo ""
    
    # Save network info
    cat > "$OUTPUT_DIR/network_info.txt" << EOF
========================================
ANDROID NETWORK INFORMATION
========================================
Test Date: $(date)
Public IP: ${PUBLIC_IP}
Country: ${COUNTRY:-Unknown}
ISP: ${ISP:-Unknown}
Carrier: ${CARRIER:-Unknown}
City: ${CITY:-Unknown}
========================================
EOF
}

# Function: Test server ports (Termux compatible)
test_server_ports() {
    echo -e "${BLUE}[3/7] Testing Server Ports...${NC}"
    
    WORKING_PORTS=()
    
    # SSH Ports
    echo -e "${CYAN}Testing SSH ports:${NC}"
    for port in 22 109 143 443; do
        echo -ne "  Port $port ... "
        
        # Use curl to test TCP connection (Termux compatible)
        if timeout 3 curl -s "telnet://${SERVER_IP}:${port}" 2>&1 | grep -q "Connected\|SSH"; then
            echo -e "${GREEN}✓ Open${NC}"
            WORKING_PORTS+=("$port")
        elif timeout 3 nc -zv "$SERVER_IP" "$port" 2>&1 | grep -q "succeeded\|open"; then
            echo -e "${GREEN}✓ Open${NC}"
            WORKING_PORTS+=("$port")
        else
            echo -e "${RED}✗ Closed${NC}"
        fi
    done
    
    echo ""
    echo -e "${GREEN}Working SSH Ports: ${#WORKING_PORTS[@]}/4${NC}"
    echo ""
    
    # Proxy Ports
    echo -e "${CYAN}Testing Proxy ports:${NC}"
    WORKING_PROXIES=()
    
    for port in 2086 3128 8080; do
        echo -ne "  Port $port ... "
        
        if timeout 3 nc -zv "$SERVER_IP" "$port" 2>&1 | grep -q "succeeded\|open"; then
            echo -e "${GREEN}✓ Open${NC}"
            WORKING_PROXIES+=("$port")
        else
            echo -e "${RED}✗ Closed${NC}"
        fi
    done
    
    echo ""
    echo -e "${GREEN}Working Proxy Ports: ${#WORKING_PROXIES[@]}/3${NC}"
    echo ""
}

# Function: Test popular SNI hosts
test_sni_hosts() {
    echo -e "${BLUE}[4/7] Testing Popular SNI Hosts...${NC}"
    
    SNI_HOSTS=(
        "video-cf.twimg.com"
        "web.whatsapp.com"
        "www.google.com"
        "googleapis.com"
        "www.facebook.com"
        "scontent.cdninstagram.com"
        "d1785e2q4eh866.cloudfront.net"
        "static.whatsapp.net"
        "api.twitter.com"
        "www.youtube.com"
    )
    
    WORKING_HOSTS=()
    
    for host in "${SNI_HOSTS[@]}"; do
        echo -ne "  Testing $host ... "
        
        # Test DNS resolution
        if host "$host" &>/dev/null 2>&1 || nslookup "$host" &>/dev/null 2>&1; then
            echo -e "${GREEN}✓ Reachable${NC}"
            WORKING_HOSTS+=("$host")
        else
            echo -e "${RED}✗ Not reachable${NC}"
        fi
    done
    
    echo ""
    echo -e "${GREEN}Working SNI Hosts: ${#WORKING_HOSTS[@]}/${#SNI_HOSTS[@]}${NC}"
    echo ""
}

# Function: Test SSH connection
test_ssh_connection() {
    echo -e "${BLUE}[5/7] Testing SSH Connection...${NC}"
    
    if [ ${#WORKING_PORTS[@]} -eq 0 ]; then
        echo -e "${RED}✗ No open SSH ports found${NC}"
        return 1
    fi
    
    TEST_PORT="${WORKING_PORTS[0]}"
    
    echo -e "${CYAN}Testing SSH on port $TEST_PORT...${NC}"
    
    # Try SSH connection
    if command -v sshpass &>/dev/null; then
        if timeout 5 sshpass -p "$SSH_PASS" ssh -o StrictHostKeyChecking=no -o ConnectTimeout=3 -p "$TEST_PORT" "${SSH_USER}@${SERVER_IP}" "echo 'SSH OK'" 2>/dev/null; then
            echo -e "${GREEN}✓ SSH connection successful!${NC}"
            return 0
        fi
    else
        echo -e "${YELLOW}⚠ sshpass not installed, skipping authentication test${NC}"
        echo -e "${YELLOW}  Install with: pkg install sshpass${NC}"
    fi
    
    echo -e "${YELLOW}⚠ SSH authentication test skipped${NC}"
    echo ""
}

# Function: Generate Android-optimized payloads
generate_payloads() {
    echo -e "${BLUE}[6/7] Generating Payloads for Android...${NC}"
    
    PAYLOAD_NUM=1
    
    # Top 5 Quick Payloads
    QUICK_FILE="$OUTPUT_DIR/QUICK_PAYLOADS.txt"
    
    cat > "$QUICK_FILE" << EOF
========================================
QUICK PAYLOADS FOR ANDROID
========================================
Generated: $(date)
Device: Android (Termux)
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}

COPY & PASTE TO HTTP CUSTOM:
========================================

PAYLOAD #1 - Twitter CDN (Best for most carriers):
---------------------------------------------------
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}

Payload:
HEAD / HTTP/1.1[crlf]Host: video-cf.twimg.com[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]BMOVE / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Faiz-Mode: true[crlf][crlf]

PAYLOAD #2 - WhatsApp (Good for mobile data):
----------------------------------------------
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}

Payload:
HEAD / HTTP/1.1[crlf]Host: web.whatsapp.com[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]CONNECT / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Online-Host: [host][crlf][crlf]

PAYLOAD #3 - With Proxy:
-------------------------
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}
Remote Proxy: ${SERVER_IP}:${WORKING_PROXIES[0]}

Payload:
HEAD / HTTP/1.1[crlf]Host: video-cf.twimg.com[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]BMOVE / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Faiz-Mode: true[crlf][crlf]

PAYLOAD #4 - Google APIs:
--------------------------
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}

Payload:
HEAD / HTTP/1.1[crlf]Host: googleapis.com[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]BMOVE / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Forward-Host: [host][crlf][crlf]

PAYLOAD #5 - Cloudfront:
-------------------------
Server: ${SERVER_IP}:${WORKING_PORTS[0]}@${SSH_USER}:${SSH_PASS}

Payload:
HEAD / HTTP/1.1[crlf]Host: d1785e2q4eh866.cloudfront.net[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]BMOVE / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Faiz-Mode: true[crlf][crlf]

========================================
START WITH PAYLOAD #1
========================================
EOF

    echo -e "${GREEN}✓ Generated 5 optimized payloads${NC}"
    echo ""
    
    # Generate detailed payloads for each working host
    DETAILED_FILE="$OUTPUT_DIR/ALL_PAYLOADS.txt"
    
    cat > "$DETAILED_FILE" << EOF
========================================
ALL PAYLOADS - DETAILED LIST
========================================
Generated: $(date)

EOF

    for host in "${WORKING_HOSTS[@]:0:10}"; do
        for port in "${WORKING_PORTS[@]:0:2}"; do
            for method in "BMOVE" "CONNECT" "GET"; do
                cat >> "$DETAILED_FILE" << PEOF

PAYLOAD #${PAYLOAD_NUM}:
--------------------
Server: ${SERVER_IP}:${port}@${SSH_USER}:${SSH_PASS}
SNI: ${host}
Method: ${method}

Payload:
HEAD / HTTP/1.1[crlf]Host: ${host}[crlf]Connection: Keep-Alive[crlf]User-Agent: [ua][crlf][crlf]${method} / HTTP/1.1[crlf]Host: [host][crlf]Upgrade: websocket[crlf]X-Faiz-Mode: true[crlf][crlf]

PEOF
                ((PAYLOAD_NUM++))
            done
        done
    done
    
    echo -e "${GREEN}✓ Total payloads generated: $((PAYLOAD_NUM - 1))${NC}"
    echo ""
}

# Function: Create summary
create_summary() {
    echo -e "${BLUE}[7/7] Creating Summary...${NC}"
    
    SUMMARY_FILE="$OUTPUT_DIR/SUMMARY.txt"
    
    cat > "$SUMMARY_FILE" << EOF
========================================
TERMUX PAYLOAD TEST SUMMARY
========================================
Test Date: $(date)
Device: Android (Termux)

YOUR NETWORK:
-------------
Public IP: ${PUBLIC_IP}
ISP: ${ISP:-Unknown}
Carrier: ${CARRIER:-Unknown}
City: ${CITY:-Unknown}

SERVER STATUS:
--------------
IP: ${SERVER_IP}
Hostname: ${SERVER_HOSTNAME}
Working SSH Ports: ${#WORKING_PORTS[@]}
Working Proxies: ${#WORKING_PROXIES[@]}
Working SNI Hosts: ${#WORKING_HOSTS[@]}

FILES CREATED:
--------------
1. QUICK_PAYLOADS.txt - Start here!
2. ALL_PAYLOADS.txt - All combinations
3. SUMMARY.txt - This file
4. network_info.txt - Network details

QUICK START:
------------
cat $OUTPUT_DIR/QUICK_PAYLOADS.txt

TEST SSH:
---------
ssh -p ${WORKING_PORTS[0]} ${SSH_USER}@${SERVER_IP}

LOCATION:
---------
All files saved in: $OUTPUT_DIR

========================================
EOF

    echo -e "${GREEN}✓ Summary created${NC}"
    echo ""
}

# Main execution
main() {
    install_termux_packages
    detect_android_network
    test_server_ports
    test_sni_hosts
    test_ssh_connection
    generate_payloads
    create_summary
    
    # Final output
    echo -e "${GREEN}========================================${NC}"
    echo -e "${GREEN}  Test Complete!${NC}"
    echo -e "${GREEN}========================================${NC}"
    echo ""
    echo -e "${YELLOW}Your Network:${NC}"
    echo -e "  ISP: ${GREEN}${ISP:-Unknown}${NC}"
    echo -e "  Public IP: ${GREEN}${PUBLIC_IP}${NC}"
    echo ""
    echo -e "${YELLOW}Connectivity:${NC}"
    echo -e "  SSH Ports: ${GREEN}${#WORKING_PORTS[@]} working${NC}"
    echo -e "  Proxies: ${GREEN}${#WORKING_PROXIES[@]} working${NC}"
    echo -e "  SNI Hosts: ${GREEN}${#WORKING_HOSTS[@]} reachable${NC}"
    echo ""
    echo -e "${YELLOW}Files Location:${NC}"
    echo -e "  ${CYAN}$OUTPUT_DIR/${NC}"
    echo ""
    echo -e "${YELLOW}Quick Start:${NC}"
    echo -e "  ${CYAN}cat $OUTPUT_DIR/QUICK_PAYLOADS.txt${NC}"
    echo ""
    echo -e "${YELLOW}View All:${NC}"
    echo -e "  ${CYAN}ls -la $OUTPUT_DIR/${NC}"
    echo ""
    
    if [ ${#WORKING_PORTS[@]} -eq 0 ]; then
        echo -e "${RED}⚠ WARNING: No SSH ports are open!${NC}"
        echo -e "${YELLOW}Check your internet connection${NC}"
        echo ""
    else
        echo -e "${GREEN}✓ Ready to connect with HTTP Custom!${NC}"
        echo ""
    fi
}

# Run main function
main
