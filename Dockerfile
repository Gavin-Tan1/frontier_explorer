# Pinned to what the host had on 2026-12-11: Ubuntu 24.04 (noble) + ROS 2 Jazzy,
# plus TurtleBot3 pinned to the exact jazzy-branch commits resolved that day.
# See README.md "Containerized setup" for how to build/run this.

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# --- ROS 2 apt repository (official ros2-apt-source method) ---
RUN apt-get update && apt-get install -y --no-install-recommends \
      curl ca-certificates gnupg lsb-release software-properties-common \
      git build-essential \
    && add-apt-repository universe \
    && ROS_APT_SOURCE_VERSION=$(curl -s https://api.github.com/repos/ros-infrastructure/ros-apt-source/releases/latest | grep -F "tag_name" | awk -F\" '{print $4}') \
    && curl -L -o /tmp/ros2-apt-source.deb "https://github.com/ros-infrastructure/ros-apt-source/releases/download/${ROS_APT_SOURCE_VERSION}/ros2-apt-source_${ROS_APT_SOURCE_VERSION}.noble_all.deb" \
    && dpkg -i /tmp/ros2-apt-source.deb \
    && rm -f /tmp/ros2-apt-source.deb \
    && rm -rf /var/lib/apt/lists/*

# --- ROS 2 Jazzy + the exact apt packages from README.md's Setup step 1 ---
RUN apt-get update && apt-get install -y --no-install-recommends \
      ros-jazzy-desktop \
      ros-jazzy-ros-gz \
      ros-jazzy-slam-toolbox \
      ros-jazzy-navigation2 \
      ros-jazzy-nav2-bringup \
      python3-colcon-common-extensions \
      python3-rosdep \
    && rm -rf /var/lib/apt/lists/*

RUN rosdep init && rosdep update

# --- tb3_ws, pinned to the jazzy-branch commits resolved on 2026-12-11 ---
# (README.md Setup step 2, with `-b jazzy` replaced by a fixed commit so
# upstream changes to those repos can't change what this image contains)
WORKDIR /root/tb3_ws/src
RUN git clone https://github.com/ROBOTIS-GIT/DynamixelSDK.git \
    && git -C DynamixelSDK checkout 516ae8632c593d7c84afd2bdee2a2fac965305cc \
    && git clone https://github.com/ROBOTIS-GIT/turtlebot3_msgs.git \
    && git -C turtlebot3_msgs checkout 9209e01b4708cf3ca5610b01dfc9586d3c7889d8 \
    && git clone https://github.com/ROBOTIS-GIT/turtlebot3.git \
    && git -C turtlebot3 checkout 6456ffffb713b28a196f0bc7ace3a99d160b98af \
    && git clone https://github.com/ROBOTIS-GIT/turtlebot3_simulations.git \
    && git -C turtlebot3_simulations checkout 45633014a14e8f438495b532a723e4ad45cbbd31

WORKDIR /root/tb3_ws
RUN apt-get update \
    && . /opt/ros/jazzy/setup.sh \
    && rosdep install --from-paths src --ignore-src -r -y \
    && rm -rf /var/lib/apt/lists/* \
    && colcon build --symlink-install

# --- frontier_explorer_ws (this repo) ---
# Kept as the last layer on purpose: editing src/ only invalidates this step
# and the one below, not the ROS/tb3_ws layers above.
WORKDIR /root/frontier_explorer_ws
COPY . .
RUN . /opt/ros/jazzy/setup.sh \
    && . /root/tb3_ws/install/setup.sh \
    && colcon build --symlink-install

# --- runtime environment, matches the host's ~/.bashrc ---
ENV TURTLEBOT3_MODEL=burger
ENV ROS_DOMAIN_ID=30

RUN echo "source /opt/ros/jazzy/setup.bash" >> /root/.bashrc \
    && echo "source /root/tb3_ws/install/setup.bash" >> /root/.bashrc \
    && echo "source /root/frontier_explorer_ws/install/setup.bash" >> /root/.bashrc

WORKDIR /root/frontier_explorer_ws

# No single foreground process: you `docker exec -it <container> bash` in
# for each of the 4 "terminals" (gazebo, slam_toolbox, rviz2, teleop).
CMD ["sleep", "infinity"]
