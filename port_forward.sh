#!/bin/bash
# ProtonVPN Port Forwarding script using natpmpc
# More reliable for ProtonVPN

INTERVAL=${1:-60}
NATPMP_GATEWAY="${NATPMP_GATEWAY:-10.2.0.1}"

echo "[*] Starting ProtonVPN Port Forward updater (interval: ${INTERVAL}s)"
echo "[*] Using NAT-PMP gateway: ${NATPMP_GATEWAY}"

# Initial gateway test
echo "[+] Testing NAT-PMP availability..."
if natpmpc -g ${NATPMP_GATEWAY} 2>&1 | grep -q "public"; then
  echo "[+] Port forwarding available on server"
else
  echo "[!] Port forwarding not available on gateway ${NATPMP_GATEWAY}"
  echo "[!] Try running: ip route to find the correct gateway"
  exit 1
fi

while true; do
  date
  echo "[+] Requesting port forward (60 second lease)..."
  
  # Request mappings for UDP and TCP
  UDP_OUTPUT=$(natpmpc -a 1 0 udp 60 -g ${NATPMP_GATEWAY} 2>&1)
  TCP_OUTPUT=$(natpmpc -a 1 0 tcp 60 -g ${NATPMP_GATEWAY} 2>&1)
  
  # Extract port from first available result
  FORWARD_PORT=""
  
  if echo "$UDP_OUTPUT" | grep -q "Mapped public port"; then
    FORWARD_PORT=$(echo "$UDP_OUTPUT" | grep "Mapped public port" | awk '{print $4}' | head -n1)
    echo "[+] UDP mapping successful: port $FORWARD_PORT"
  fi
  
  if echo "$TCP_OUTPUT" | grep -q "Mapped public port"; then
    TCP_PORT=$(echo "$TCP_OUTPUT" | grep "Mapped public port" | awk '{print $4}' | head -n1)
    echo "[+] TCP mapping successful: port $TCP_PORT"
    # Use TCP port if available
    if [ -n "$TCP_PORT" ]; then
      FORWARD_PORT=$TCP_PORT
    fi
  fi
  
  # Update Transmission if we have a mapped port
  if [ -n "$FORWARD_PORT" ] && [ "$FORWARD_PORT" -gt 0 ]; then
    CONFIG_FILE="/config/settings.json"
    if [ -f "$CONFIG_FILE" ]; then
      # Update port in config
      jq ".\"peer-port\" = $FORWARD_PORT" "$CONFIG_FILE" > "${CONFIG_FILE}.tmp" && \
      mv "${CONFIG_FILE}.tmp" "$CONFIG_FILE"
      echo "[*] Updated Transmission peer port to $FORWARD_PORT in config"
      
      # Signal Transmission to reload configuration
      if pkill -HUP transmission-daemon 2>/dev/null; then
        echo "[*] Signaled Transmission to reload config"
      fi
    else
      echo "[!] Config file not found: $CONFIG_FILE"
    fi
  else
    echo "[!] No valid port forward obtained"
  fi

  echo "[*] Sleeping for ${INTERVAL}s..."
  echo ""
  sleep $INTERVAL
done
