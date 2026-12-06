ARG SRS_JBPF_IMAGE_TAG=latest
ARG MARCH=x86-64-v3

# =============================
# Stage 1: Build libzmq + czmq
FROM ghcr.io/microsoft/jrtc-apps/srs-jbpf:${SRS_JBPF_IMAGE_TAG} AS builder
# advaya -a3: libzmq/czmq pinned (were cloned from master). See pins/README.md.
ARG LIBZMQ_COMMIT=46493370217ac135246617fa2f6ac819d8b61bfc
ARG CZMQ_COMMIT=549762f7d003ed881d0c528ce097d0115ca90c2f

# Install build dependencies
RUN tdnf install -y \
      git autoconf automake libtool pkg-config libuuid-devel make gcc cpp && \
    tdnf clean all

WORKDIR /zmq

# Build libzmq
RUN git init -q libzmq && \
    cd libzmq && \
    git fetch -q --depth 1 https://github.com/zeromq/libzmq.git ${LIBZMQ_COMMIT} && \
    git checkout -q FETCH_HEAD && \
    test "$(git rev-parse HEAD)" = "${LIBZMQ_COMMIT}" && \
    ./autogen.sh && \
    ./configure && \
    make -j$(nproc) && \
    make install && \
    ldconfig

# Build czmq
RUN git init -q czmq && \
    cd czmq && \
    git fetch -q --depth 1 https://github.com/zeromq/czmq.git ${CZMQ_COMMIT} && \
    git checkout -q FETCH_HEAD && \
    test "$(git rev-parse HEAD)" = "${CZMQ_COMMIT}" && \
    ./autogen.sh && \
    ./configure && \
    make -j$(nproc) && \
    make install && \
    ldconfig

# =============================
# Stage 2: Runtime Image
# =============================
FROM ghcr.io/microsoft/jrtc-apps/srs-jbpf:${SRS_JBPF_IMAGE_TAG}

ARG MARCH

# Copy only installed libs/binaries from builder
COPY --from=builder /usr/local /usr/local

# Install build dependencies
RUN tdnf install -y gettext iproute && \
    tdnf clean all

# Update dynamic linker cache
RUN ldconfig

# Verify installation (optional)
RUN ldconfig -p | grep zmq || true

WORKDIR /src/build
RUN rm -rf * /out
RUN cmake .. -DENABLE_ZEROMQ=ON -DENABLE_JBPF=ON -DINITIALIZE_SUBMODULES=OFF -DMARCH=${MARCH} -DCMAKE_C_FLAGS="-Wno-error=unused-variable"
RUN make -j VERBOSE=1
RUN make install

WORKDIR /opt/Scripts

ENTRYPOINT ["/bin/bash"]
