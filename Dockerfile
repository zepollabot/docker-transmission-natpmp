FROM debian:trixie-slim

LABEL maintainer="Pietro"
LABEL description="Transmission + Port Forwarding (WireGuard on router)"

# Install natpmpc, Transmission and dependencies
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        natpmpc \
        libnatpmp1 \
        iproute2 \
        iputils-ping \
        curl \
        jq \
        procps \
        transmission-daemon \
        transmission-cli && \
    rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

# Verify natpmpc version
RUN apt policy natpmpc libnatpmp*

# Create directories
RUN mkdir -p /config /downloads /watch /scripts
VOLUME ["/config", "/downloads", "/watch"]

# Copy scripts
COPY port_forward.sh /scripts/port_forward.sh
COPY diagnose_gateway.sh /scripts/diagnose_gateway.sh
RUN chmod +x /scripts/port_forward.sh /scripts/diagnose_gateway.sh

# Expose Transmission WebUI + peer ports
EXPOSE 9091 51413/tcp 51413/udp

# Environment variables
ENV NATPMP_GATEWAY=10.2.0.1 \
    PF_INTERVAL=45

# Startup script
CMD ["bash", "-c", "\
    echo '=== Container Transmission + ProtonVPN Port Forwarding ===' && \
    echo 'WireGuard must already be active on the router' && \
    echo '' && \
    echo 'Testing internet connection...' && \
    if ! ping -c 1 8.8.8.8 > /dev/null 2>&1; then \
        echo 'No internet connection available'; \
        exit 1; \
    fi && \
    echo 'Internet connection OK' && \
    echo '' && \
    echo 'Current public IP:' && \
    PUBLIC_IP=$(curl -s --max-time 5 ip.me || echo 'N/A') && \
    echo \"$PUBLIC_IP\" && \
    if echo \"$PUBLIC_IP\" | grep -qE '^(185\\.159\\.|91\\.134\\.|149\\.34\\.)'; then \
        echo 'Looks like a ProtonVPN IP'; \
    else \
        echo 'Warning: might not be a ProtonVPN IP'; \
    fi && \
    echo '' && \
    echo 'Container IP:' && \
    hostname -I && \
    echo '' && \
    if [ -z \"$NATPMP_GATEWAY\" ] || [ \"$NATPMP_GATEWAY\" = '10.2.0.1' ]; then \
        echo 'Using default gateway: ${NATPMP_GATEWAY:-10.2.0.1}'; \
        echo 'If it does not work, run diagnostics:'; \
        echo 'docker exec <container> /scripts/diagnose_gateway.sh'; \
        echo ''; \
    fi && \
    sleep 3 && \
    echo '[+] Starting ProtonVPN NAT-PMP port forwarding (background loop)...' && \
    nohup /scripts/port_forward.sh ${PF_INTERVAL} > /config/port_forward.log 2>&1 & \
    echo '[+] Waiting 30s for port forwarding to initialize...' && \
    sleep 30 && \
    echo '[+] Starting Transmission...' && \
    exec transmission-daemon -f -g /config \
"]
