ARG ISAACSIM_BASE_IMAGE=nvcr.io/nvidia/isaac-sim
ARG ISAACSIM_VERSION=6.2.0

FROM ${ISAACSIM_BASE_IMAGE}:${ISAACSIM_VERSION}

# ARGs declared before FROM are not visible after it, so redeclare here
ARG ROS_DISTRO=jazzy

ENV DEBIAN_FRONTEND=noninteractive \
    ROS_DISTRO=${ROS_DISTRO} \
    ROS_DOMAIN_ID=0 \
    RMW_IMPLEMENTATION=rmw_cyclonedds_cpp \
    LANG=C.UTF-8 \
    ACCEPT_EULA=Y \
    PRIVACY_CONSENT=Y

SHELL ["/bin/bash", "-c"]
USER root

# --- basic tooling ---
RUN --mount=type=cache,target=/var/cache/apt \
    apt-get update && apt-get install -y --no-install-recommends \
      sudo build-essential cmake git wget curl \
      libglib2.0-0 ncurses-term ffmpeg \
      software-properties-common && \
    rm -rf /var/lib/apt/lists/*

# --- ROS 2 (codename is taken from the base image, not hardcoded) ---
RUN --mount=type=cache,target=/var/cache/apt \
    add-apt-repository universe && \
    curl -sSL https://raw.githubusercontent.com/ros/rosdistro/master/ros.key \
      -o /usr/share/keyrings/ros-archive-keyring.gpg && \
    echo "deb [arch=$(dpkg --print-architecture) signed-by=/usr/share/keyrings/ros-archive-keyring.gpg] http://packages.ros.org/ros2/ubuntu $(. /etc/os-release && echo $VERSION_CODENAME) main" \
      > /etc/apt/sources.list.d/ros2.list && \
    apt-get update && apt-get install -y --no-install-recommends \
      ros-${ROS_DISTRO}-ros-base \
      ros-${ROS_DISTRO}-vision-msgs \
      ros-${ROS_DISTRO}-rmw-cyclonedds-cpp \
      ros-${ROS_DISTRO}-rmw-fastrtps-cpp \
      ros-${ROS_DISTRO}-ackermann-msgs \
    #   ros-${ROS_DISTRO}-topic-based-ros2-control \
      ros-dev-tools && \
    rm -rf /var/lib/apt/lists/* && \
    echo "source /opt/ros/${ROS_DISTRO}/setup.bash" >> /root/.bashrc

# --- overlay workspace ---
COPY overlay_ws/ /overlay_ws/
WORKDIR /overlay_ws
RUN source /opt/ros/${ROS_DISTRO}/setup.bash && \
    colcon build --symlink-install \
      --cmake-clean-cache \
      --event-handlers desktop_notification- status- \
      --cmake-args -DCMAKE_BUILD_TYPE=Release && \
    echo "source /overlay_ws/install/setup.bash" >> /root/.bashrc

WORKDIR /isaac-sim
CMD ["/bin/bash"]