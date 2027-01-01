FROM ghcr.io/actions/actions-runner:2.339.1@sha256:c42d2486c3e48af611257202bf1616cceaa916d5b56d5a1c84a5a138d206e84f
USER root
# The manual checks need the Actions Node runtime, but no package manager or Docker engine.
RUN rm -rf /usr/bin/containerd* /usr/bin/ctr /usr/bin/runc /usr/bin/docker* \
      /usr/local/lib/docker/cli-plugins /home/runner/externals/node24/lib/node_modules \
      /home/runner/externals/node24/bin/npm /home/runner/externals/node24/bin/npx \
      /home/runner/externals/node24/bin/corepack
RUN echo 'deb https://snapshot.ubuntu.com/ubuntu/20261230T000000Z/ noble-security main' > /tmp/security.list && \
    export DEBIAN_FRONTEND=noninteractive && \
    apt-get -o Dir::Etc::sourcelist=/tmp/security.list -o Dir::Etc::sourceparts=- update --error-on=any && \
    apt-get -o Dir::Etc::sourcelist=/tmp/security.list -o Dir::Etc::sourceparts=- install -y --no-install-recommends --only-upgrade \
      libc6=2.39-0ubuntu8.14 libc-bin=2.39-0ubuntu8.14 login=1:4.13+dfsg1-4ubuntu3.4 passwd=1:4.13+dfsg1-4ubuntu3.4 && \
    rm -rf /var/lib/apt/lists/* /tmp/security.list
COPY --chmod=555 start.sh /start.sh
RUN install -d -m 0700 -o runner -g runner /home/runner/state
USER runner
WORKDIR /home/runner
ENTRYPOINT ["/start.sh"]
