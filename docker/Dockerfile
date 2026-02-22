FROM osrf/ros:humble-desktop

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8
ENV LC_ALL=C.UTF-8

# Basic tools + turtlesim + GUI stack (XFCE + VNC + noVNC)
RUN apt-get update && apt-get install -y --no-install-recommends \
    ros-humble-turtlesim \
    ros-humble-teleop-twist-keyboard \
    python3-colcon-common-extensions \
    git curl wget vim nano \
    xfce4 xfce4-terminal xfce4-session dbus-x11 x11-xserver-utils xterm \
    tigervnc-standalone-server tigervnc-common tigervnc-tools \
    novnc websockify \
    mesa-utils \
  && rm -rf /var/lib/apt/lists/*

# Workspace
RUN mkdir -p /root/ros2_ws/src
WORKDIR /root/ros2_ws
RUN echo "source /opt/ros/humble/setup.bash" >> /root/.bashrc

# noVNC helper script
RUN mkdir -p /opt/startup
COPY start.sh /opt/startup/start.sh
RUN chmod +x /opt/startup/start.sh

EXPOSE 5901 6080
CMD ["/opt/startup/start.sh"]