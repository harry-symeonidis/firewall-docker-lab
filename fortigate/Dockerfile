# Runs a FortiGate-VM (KVM build) under QEMU/KVM. The FortiGate image is not part of this image:
# it is read from the images folder when the container starts.
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      qemu-system-x86 qemu-utils iproute2 xorriso unzip socat curl ca-certificates \
 && rm -rf /var/lib/apt/lists/*

COPY entrypoint.sh render-day0 console /usr/local/bin/
COPY day0.conf /usr/local/share/fortigate/day0.conf
RUN chmod 0755 /usr/local/bin/entrypoint.sh /usr/local/bin/render-day0 /usr/local/bin/console

HEALTHCHECK --interval=5s --timeout=3s --start-period=15m CMD test -f /run/fortigate/ready
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
