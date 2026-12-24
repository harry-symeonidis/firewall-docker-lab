#!/bin/sh
# Starts the desktop: sends all traffic and DNS through the FortiGate, then runs XFCE on a VNC
# display that noVNC serves on port 6080.
set -eu

: "${FGT_LAN_IP:?}" "${TESTSITE_IP:?}"
RESOLUTION=${DESKTOP_RESOLUTION:-1600x900}
SECRET=/run/secrets/desktop_password
USER_NAME=lab
HOME_DIR=/home/$USER_NAME

if [ ! -s "$SECRET" ]; then
    echo "DESKTOP_PASSWORD is empty: set it in .env" >&2
    exit 1
fi

# The FortiGate is the only way out. Docker does no NAT for this network either, so traffic that
# skipped the FortiGate would not get far.
ip route replace default via "$FGT_LAN_IP"
echo "nameserver $FGT_LAN_IP" > /etc/resolv.conf

# The start page, with this lab's addresses
sed -e "s/@@FGT_LAN_IP@@/$FGT_LAN_IP/g" -e "s/@@TESTSITE_IP@@/$TESTSITE_IP/g" \
    /usr/local/share/lab/start.html > /usr/local/share/lab/index.html
printf 'FGT_LAN_IP=%s\nTESTSITE_IP=%s\n' "$FGT_LAN_IP" "$TESTSITE_IP" > /etc/lab.conf

# The desktop account, which may use sudo with its password
if ! id "$USER_NAME" >/dev/null 2>&1; then
    useradd --create-home --shell /bin/bash --groups sudo "$USER_NAME"
    # XFCE's default panel, without asking on the first login
    mkdir -p "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml"
    cp /etc/xdg/xfce4/panel/default.xml "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml"
fi
printf '%s:%s\n' "$USER_NAME" "$(cat "$SECRET")" | chpasswd
mkdir -p "$HOME_DIR/.vnc"
vncpasswd -f < "$SECRET" > "$HOME_DIR/.vnc/passwd"
chmod 0600 "$HOME_DIR/.vnc/passwd"
chown -R "$USER_NAME:$USER_NAME" "$HOME_DIR"

# The system bus the desktop asks for
mkdir -p /run/dbus
rm -f /run/dbus/pid
dbus-daemon --system --fork

rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
runuser -u "$USER_NAME" -- Xvnc :1 -geometry "$RESOLUTION" -depth 24 -localhost \
    -rfbport 5901 -rfbauth "$HOME_DIR/.vnc/passwd" -SecurityTypes VncAuth -AlwaysShared \
    >/dev/null 2>&1 &
# The session starts again if someone logs out of it
runuser -u "$USER_NAME" -- sh -c 'export DISPLAY=:1 HOME='"$HOME_DIR"'; cd; while :; do dbus-launch --exit-with-session startxfce4; sleep 2; done' \
    > "$HOME_DIR/.xsession-errors" 2>&1 &

echo "[desktop] Ready on port 6080, through the FortiGate at $FGT_LAN_IP"
exec websockify --web /usr/share/novnc 6080 localhost:5901
