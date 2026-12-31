FROM apache/apisix:3.21.0-ubuntu@sha256:398ded33cde36b60ca7f5dd58e8d8132b41afffaf7ac4bb72db8491fc316fe55
USER root
# Pin the signed Ubuntu archive for security fixes missing from the APISIX release.
RUN echo 'deb https://snapshot.ubuntu.com/ubuntu/20261230T000000Z/ noble-security main' > /tmp/security.list && \
    export DEBIAN_FRONTEND=noninteractive && \
    apt-get -o Dir::Etc::sourcelist=/tmp/security.list -o Dir::Etc::sourceparts=- update --error-on=any && \
    apt-get -o Dir::Etc::sourcelist=/tmp/security.list -o Dir::Etc::sourceparts=- install -y --no-install-recommends --only-upgrade \
      libc6=2.39-0ubuntu8.14 libc-bin=2.39-0ubuntu8.14 login=1:4.13+dfsg1-4ubuntu3.4 passwd=1:4.13+dfsg1-4ubuntu3.4 && \
    rm -rf /var/lib/apt/lists/* /tmp/security.list
COPY --chmod=444 config.yaml apisix.yaml /usr/local/apisix/conf/
COPY --chmod=444 ready.sh /ready.sh
USER apisix
