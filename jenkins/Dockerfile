
FROM jenkins/jenkins:lts-jdk21

USER root

ARG GO_VERSION=1.25.5
ARG TARGETARCH

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      curl tar ca-certificates docker.io && \
    curl -fsSL "https://go.dev/dl/go${GO_VERSION}.linux-${TARGETARCH}.tar.gz" \
      -o /tmp/go.tar.gz && \
    tar -C /usr/local -xzf /tmp/go.tar.gz && \
    rm /tmp/go.tar.gz && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

ENV PATH="/usr/local/go/bin:${PATH}"

USER jenkins