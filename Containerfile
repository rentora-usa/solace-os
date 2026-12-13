# Solace OS: an atomic, image-based desktop built on Fedora bootc.
# Every build of this file is one immutable "snapshot" of the whole OS.

ARG FEDORA_VERSION=44
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

ARG FEDORA_VERSION=44
ARG SOLACE_VERSION=14.2
ARG SOLACE_CODENAME=Aurora
ARG SOLACE_BUILD=0

ENV SOLACE_VERSION=${SOLACE_VERSION} \
    SOLACE_CODENAME=${SOLACE_CODENAME} \
    SOLACE_BUILD=${SOLACE_BUILD} \
    FEDORA_VERSION=${FEDORA_VERSION}

COPY build_files/ /tmp/build/
COPY system_files/ /

RUN bash /tmp/build/build.sh && \
    rm -rf /tmp/build /var/cache/* /var/log/* /var/tmp/* && \
    bootc container lint

LABEL org.opencontainers.image.title="Solace OS" \
      org.opencontainers.image.description="An operating system that keeps pace with you." \
      org.opencontainers.image.version="${SOLACE_VERSION}.${SOLACE_BUILD}" \
      org.opencontainers.image.licenses="GPL-3.0-only" \
      containers.bootc="1"
