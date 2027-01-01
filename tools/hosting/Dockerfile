# A rented computer as a provider hands it over: Ubuntu, systemd, SSH, and the login ubuntu
# that may use sudo. "mac" stands for the creator's own computer.
FROM ubuntu:24.04
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update -q && apt-get install -y -q systemd systemd-sysv openssh-server sudo curl unzip zip ca-certificates python3 perl \
    && systemctl mask systemd-resolved systemd-networkd getty.target console-getty.service systemd-logind.service
RUN (id ubuntu || useradd -m -s /bin/bash ubuntu) && useradd -m -s /bin/bash mac && echo 'ubuntu ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/90-cloud
STOPSIGNAL SIGRTMIN+3
CMD ["/sbin/init"]
