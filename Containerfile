# Solace OS: an atomic, image-based desktop built on Fedora bootc.
# Every build of this file is one immutable "snapshot" of the whole OS.

ARG FEDORA_VERSION=44

# ---------------------------------------------------------------------------
# Stage 1: build Quickshell (the toolkit the Solace desktop runs on).
# Quickshell uses private Qt APIs and must be compiled against the exact Qt
# release it runs with, so it's built here from the same Fedora repos, on the
# same day, as the final image. build.sh refuses to continue if they differ.
# ---------------------------------------------------------------------------
FROM quay.io/fedora/fedora:${FEDORA_VERSION} AS quickshell
ARG QUICKSHELL_REF=v0.3.2
RUN dnf -y install --setopt=install_weak_deps=False --skip-unavailable \
      git cmake ninja-build gcc-c++ pkgconf-pkg-config \
      qt6-qtbase-devel qt6-qtbase-private-devel \
      qt6-qtdeclarative-devel qt6-qtdeclarative-private-devel \
      qt6-qtwayland-devel qt6-qtshadertools-devel qt6-qtsvg-devel spirv-tools \
      cli11-devel libdrm-devel mesa-libgbm-devel vulkan-headers \
      wayland-devel wayland-protocols-devel \
      jemalloc-devel pipewire-devel pam-devel polkit-devel glib2-devel libxcb-devel \
 && git clone --depth 1 --branch "${QUICKSHELL_REF}" https://github.com/quickshell-mirror/quickshell.git /src \
 && cmake -GNinja -S /src -B /build \
      -DCMAKE_BUILD_TYPE=RelWithDebInfo \
      -DCMAKE_INSTALL_PREFIX=/usr \
      -DINSTALL_QML_PREFIX=lib64/qt6/qml \
      -DDISTRIBUTOR="Solace OS" \
      -DCRASH_HANDLER=OFF \
      -DHYPRLAND=OFF -DI3=OFF \
 && cmake --build /build \
 && DESTDIR=/out cmake --install /build \
 && mkdir -p /out/usr/share/solace \
 && rpm -q --qf '%{VERSION}\n' qt6-qtbase > /out/usr/share/solace/quickshell-built-with-qt

# ---------------------------------------------------------------------------
# Stage 2: the OS image.
# ---------------------------------------------------------------------------
FROM quay.io/fedora/fedora-bootc:${FEDORA_VERSION}

ARG FEDORA_VERSION=44
ARG SOLACE_VERSION=14.2
ARG SOLACE_CODENAME=Aurora
ARG SOLACE_BUILD=0

ENV SOLACE_VERSION=${SOLACE_VERSION} \
    SOLACE_CODENAME=${SOLACE_CODENAME} \
    SOLACE_BUILD=${SOLACE_BUILD} \
    FEDORA_VERSION=${FEDORA_VERSION}

COPY --from=quickshell /out/ /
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
