# A small Linux desktop behind the FortiGate: XFCE and Firefox, served to a browser by noVNC.
#
# Nothing secret is baked in: the account and the VNC password are set when the container starts.
FROM debian:trixie-slim

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      xfce4 xfce4-terminal dbus dbus-x11 xfonts-base fonts-dejavu-core adwaita-icon-theme \
      tigervnc-standalone-server tigervnc-tools novnc websockify \
      firefox-esr \
      iproute2 iputils-ping traceroute mtr-tiny dnsutils curl ca-certificates \
      sudo procps less nano \
 && rm -rf /var/lib/apt/lists/* \
 # noVNC's page connects straight away and resizes the desktop to the browser window
 && printf '<meta http-equiv="refresh" content="0; url=vnc.html?autoconnect=1&resize=remote">\n' \
      > /usr/share/novnc/index.html

COPY policies.json /usr/lib/firefox-esr/distribution/policies.json
COPY start.html /usr/local/share/lab/start.html
COPY lab-start.desktop /etc/xdg/autostart/lab-start.desktop
COPY entrypoint.sh lab-check /usr/local/bin/
RUN chmod 0755 /usr/local/bin/entrypoint.sh /usr/local/bin/lab-check

EXPOSE 6080
ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
