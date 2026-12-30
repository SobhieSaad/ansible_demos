FROM ubuntu:24.04
RUN apt-get update && apt-get install -y ansible openssh-server python3 \
 && mkdir -p /run/sshd /root/.ssh && chmod 700 /root/.ssh \
 && ssh-keygen -t ed25519 -N "" -f /root/.ssh/id_ed25519 \
 && cp /root/.ssh/id_ed25519.pub /root/.ssh/authorized_keys
ENV ANSIBLE_HOST_KEY_CHECKING=False
CMD ["/usr/sbin/sshd", "-D"]