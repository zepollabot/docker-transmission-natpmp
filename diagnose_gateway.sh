#!/bin/bash
echo "=== NAT-PMP Gateway Diagnostics ==="
echo ""

echo "Container IP:"
hostname -I
echo ""

echo "Route table:"
ip route
echo ""

echo "Testing common gateways:"
echo ""

# Test various possible gateways
for gw in 10.2.0.1 $(ip route | grep default | awk '{print $3}'); do
    if [ ! -z "$gw" ]; then
        echo "======================================"
        echo "Testing gateway: $gw"
        echo "======================================"
        timeout 3 natpmpc -g $gw 2>&1 | head -n 10
        echo ""
    fi
done

echo ""
echo "SUGGESTION:"
echo "If one of the gateways above works, recreate the container with:"
echo "docker run -d --name transmission-natpmp \\"
echo "  -e NATPMP_GATEWAY=WORKING_GATEWAY_IP \\"
echo "  --restart unless-stopped \\"
echo "  <your-image>"
