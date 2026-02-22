#!/usr/bin/env bash
set -e

export DISPLAY=:1
export VNC_PORT=${VNC_PORT:-5901}
export NOVNC_PORT=${NOVNC_PORT:-6080}
export VNC_COL_DEPTH=${VNC_COL_DEPTH:-24}
export VNC_RESOLUTION=${VNC_RESOLUTION:-1920x1080}
export VNC_PW=${VNC_PW:-ros2}

source /opt/ros/humble/setup.bash

# ---- non-interactive VNC password file ----
mkdir -p /root/.vnc
PASSFILE="/root/.vnc/passwd"

if command -v vncpasswd >/dev/null 2>&1; then
  printf "%s" "$VNC_PW" | vncpasswd -f > "$PASSFILE"
elif command -v tigervncpasswd >/dev/null 2>&1; then
  printf "%s" "$VNC_PW" | tigervncpasswd -f > "$PASSFILE"
else
  echo "[ERROR] vncpasswd/tigervncpasswd not found. Install tigervnc-tools."
  exit 1
fi
chmod 600 "$PASSFILE"

# ---- runtime dir for desktop apps (container-safe) ----
export XDG_RUNTIME_DIR=/tmp/runtime-root
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# ---- robust XFCE startup under DBus (prevents 'exited too early') ----
cat > /root/.vnc/xstartup << 'EOF'
#!/bin/sh
unset SESSION_MANAGER
unset DBUS_SESSION_BUS_ADDRESS

export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export XDG_RUNTIME_DIR=/tmp/runtime-root
mkdir -p "$XDG_RUNTIME_DIR"
chmod 700 "$XDG_RUNTIME_DIR"

# Start XFCE inside a DBus session; otherwise XFCE often exits immediately in containers
exec dbus-launch --exit-with-session startxfce4
EOF
chmod +x /root/.vnc/xstartup

# ---- cleanup old locks and stale server ----
rm -rf /tmp/.X1-lock /tmp/.X11-unix/X1 || true
vncserver -kill :1 >/dev/null 2>&1 || true

# ---- start VNC server ----
vncserver :1 \
  -geometry "${VNC_RESOLUTION}" \
  -depth "${VNC_COL_DEPTH}" \
  -localhost no \
  -PasswordFile "$PASSFILE"

# ---- start noVNC ----
websockify --web=/usr/share/novnc/ "${NOVNC_PORT}" localhost:${VNC_PORT} &

echo "============================================================"
echo "noVNC URL: http://<SERVER_IP>:${NOVNC_PORT}/vnc.html"
echo "VNC password: ${VNC_PW}"
echo "============================================================"

tail -f /dev/null