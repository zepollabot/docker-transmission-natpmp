# docker-transmission-natpmp

A Docker container for Transmission BitTorrent client with automatic port forwarding using NAT-PMP protocol. This project was created to work with a WireGuard ProtonVPN setup on the router and is ready to use with QNAP Container Station.

## Overview

This container combines Transmission (a lightweight BitTorrent client) with automatic port forwarding for ProtonVPN. It uses NAT-PMP (NAT Port Mapping Protocol) to automatically request and maintain port forwards from ProtonVPN servers, ensuring optimal peer connectivity for your torrents.

## Features

- **Transmission**: Latest version of the Transmission BitTorrent client
- **Automatic Port Forwarding**: Automatically requests and maintains port forwards from ProtonVPN using NAT-PMP
- **Dynamic Port Updates**: Automatically updates Transmission configuration when new ports are assigned
- **WireGuard Compatible**: Designed to work with WireGuard ProtonVPN setup on your router
- **QNAP Ready**: Optimized for use with QNAP Container Station
- **Health Checks**: Built-in diagnostics for troubleshooting gateway issues
- **Persistent Configuration**: Volumes for config, downloads, and watch directories

## Prerequisites

- **WireGuard ProtonVPN on Router**: WireGuard must already be active and configured on your router
- **Docker**: Docker installed on your system (or QNAP Container Station)
- **ProtonVPN Account**: A ProtonVPN account with port forwarding support (available on certain server locations)

## Installation

### Building the Image

```bash
docker build -t docker-transmission-natpmp .
```

### Running with Docker

```bash
docker run -d \
  --name transmission-natpmp \
  --cap-add=NET_ADMIN \
  -e NATPMP_GATEWAY=10.2.0.1 \
  -e PF_INTERVAL=45 \
  -v /path/to/config:/config \
  -v /path/to/downloads:/downloads \
  -v /path/to/watch:/watch \
  -p 9091:9091 \
  --restart unless-stopped \
  docker-transmission-natpmp
```

### QNAP Container Station Setup

1. **Build or Import the Image**:
   - Build the image using Container Station's build feature, or
   - Import a pre-built image

2. **Create Container**:
   - Open Container Station
   - Click "Create" → "Create Application"
   - Use the following configuration:

```yaml
services:
  transmission-natpmp:
    image: docker-transmission-natpmp
    container_name: transmission-natpmp
    cap_add:
      - NET_ADMIN
    environment:
      - NATPMP_GATEWAY=10.2.0.1
      - PF_INTERVAL=45
    volumes:
      - /share/Container/transmission/config:/config
      - /share/Container/transmission/downloads:/downloads
      - /share/Container/transmission/watch:/watch
    ports:
      - 9091:9091
    restart: unless-stopped
```

3. **Adjust Paths**: Modify the volume paths to match your QNAP share structure

## Configuration

### Environment Variables

- `NATPMP_GATEWAY` (default: `10.2.0.1`): The NAT-PMP gateway IP address. This is typically the WireGuard interface gateway on your router.
- `PF_INTERVAL` (default: `45`): Interval in seconds between port forward renewal requests. Port forwards are typically leased for 60 seconds, so renewing every 45 seconds ensures continuous connectivity.

### Volumes

- `/config`: Transmission configuration directory (persists settings.json and other config files)
- `/downloads`: Directory where completed downloads are stored
- `/watch`: Directory monitored for new .torrent files (auto-adds torrents)

### Ports

- `9091`: Transmission WebUI (web interface)
- `51413/tcp` and `51413/udp`: Default peer ports (will be updated automatically by port forwarding script)

## Usage

### Accessing Transmission WebUI

Once the container is running, access the Transmission WebUI at:
```
http://your-host-ip:9091
```

### Default Transmission Settings

The container uses default Transmission settings. You can configure Transmission through:
- The WebUI (recommended)
- Editing `/config/settings.json` directly (requires container restart or config reload)

### Automatic Port Forwarding

The port forwarding script runs automatically in the background:
- Requests new port forwards every 45 seconds (configurable via `PF_INTERVAL`)
- Updates Transmission's peer port configuration automatically
- Logs activity to `/config/port_forward.log`

### Checking Port Forward Status

View the port forwarding log:
```bash
docker exec transmission-natpmp cat /config/port_forward.log
```

## Troubleshooting

### Port Forwarding Not Working

If port forwarding fails, the container will display warnings. Common issues:

1. **Incorrect Gateway IP**: The default gateway `10.2.0.1` may not match your WireGuard setup.

   **Solution**: Run the diagnostics script to find the correct gateway:
   ```bash
   docker exec transmission-natpmp /scripts/diagnose_gateway.sh
   ```

   Then recreate the container with the correct gateway:
   ```bash
   docker run -d \
     --name transmission-natpmp \
     -e NATPMP_GATEWAY=<WORKING_GATEWAY_IP> \
     # ... other options
   ```

2. **WireGuard Not Active**: Ensure WireGuard is running on your router.

3. **ProtonVPN Server**: Not all ProtonVPN servers support port forwarding. Ensure you're connected to a server that supports it.

### Container Can't Reach Internet

The container performs an initial internet connectivity test. If it fails:
- Check your WireGuard connection on the router
- Verify DNS settings
- Ensure the container has proper network access

### Transmission Not Starting

- Check container logs: `docker logs transmission-natpmp`
- Verify volume permissions (especially `/config`)
- Ensure Transmission config directory is writable

### Finding the Correct Gateway

The `diagnose_gateway.sh` script tests common gateway IPs:
- `10.2.0.1` (default WireGuard gateway)
- Default route gateway from `ip route`

Run it and use the gateway that responds successfully.

## How It Works

1. **Container Startup**:
   - Tests internet connectivity
   - Displays current public IP (verifies ProtonVPN connection)
   - Starts port forwarding script in background
   - Waits 30 seconds for initial port forward
   - Starts Transmission daemon

2. **Port Forwarding Loop**:
   - Requests UDP and TCP port mappings via NAT-PMP
   - Extracts the assigned port number
   - Updates Transmission's `settings.json` with new peer port
   - Sends HUP signal to Transmission to reload configuration
   - Repeats every `PF_INTERVAL` seconds

3. **Transmission**:
   - Runs with updated peer port configuration
   - Maintains optimal peer connectivity through port forwarding

## Project Structure

```
.
├── Dockerfile              # Main container definition
├── port_forward.sh         # NAT-PMP port forwarding script
├── diagnose_gateway.sh     # Gateway diagnostics tool
└── README.md              # This file
```

## License

This project is provided as-is. Transmission is licensed under GPL v2. Please refer to Transmission's license for details.

## Contributing

Contributions are welcome! Please feel free to submit issues or pull requests.

## Acknowledgments

- Transmission project: https://transmissionbt.com/
- ProtonVPN: https://protonvpn.com/
- NAT-PMP protocol implementation using `natpmpc`

## Support

For issues related to:
- **Transmission**: See [Transmission documentation](https://github.com/transmission/transmission)
- **ProtonVPN**: See [ProtonVPN support](https://protonvpn.com/support)
- **This container**: Open an issue on GitHub

