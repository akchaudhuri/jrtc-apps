ARG BASE_IMAGE_TAG=latest

FROM ghcr.io/microsoft/jrtc-apps/base/srs:${BASE_IMAGE_TAG}
# advaya -a3: libzmq/czmq pinned (were cloned from master). See pins/README.md.
ARG LIBZMQ_COMMIT=46493370217ac135246617fa2f6ac819d8b61bfc
ARG CZMQ_COMMIT=549762f7d003ed881d0c528ce097d0115ca90c2f

RUN tdnf install -y \
      git autoconf automake libtool pkg-config libuuid-devel make gcc cpp libconfig-devel libxcrypt-devel libconfig-devel which && \
    tdnf clean all
    
# downgrade gcc from 13 to 11
RUN tdnf install -y gcc gcc-c++ make wget tar bzip2 gmp-devel mpfr-devel libmpc-devel file glibc-devel
WORKDIR /tmp
RUN wget -q https://ftp.gnu.org/gnu/gcc/gcc-11.4.0/gcc-11.4.0.tar.xz && \
    echo "3f2db222b007e8a4a23cd5ba56726ef08e8b1f1eb2055ee72c1402cea73a8dd9  gcc-11.4.0.tar.xz" | sha256sum -c -
RUN tar -xf gcc-11.4.0.tar.xz
WORKDIR /tmp/gcc-11.4.0
RUN ./contrib/download_prerequisites
WORKDIR /tmp/gcc-11.4.0/build
RUN ../configure --disable-multilib --enable-languages=c,c++ --prefix=/usr/local/gcc-11
RUN make -j$(nproc) 
RUN make install
# Point system gcc/g++ to gcc-11
RUN ln -sf /usr/local/gcc-11/bin/gcc /usr/bin/gcc && \
    ln -sf /usr/local/gcc-11/bin/g++ /usr/bin/g++
RUN gcc -v

# manually load boost version
RUN tdnf remove -y boost-devel
WORKDIR /opt
RUN wget -q https://downloads.sourceforge.net/project/boost/boost/1.83.0/boost_1_83_0.tar.gz && \
    echo "c0685b68dd44cc46574cce86c4e17c0f611b15e195be9848dfd0769a0a207628  boost_1_83_0.tar.gz" | sha256sum -c -
RUN tar xzf boost_1_83_0.tar.gz
WORKDIR /opt/boost_1_83_0
RUN ./bootstrap.sh --with-libraries=program_options
RUN ./b2 cxxflags="-std=c++17" --prefix=/usr/local install

# Build libzmq
WORKDIR /zmq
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
WORKDIR /zmq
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


ENTRYPOINT ["/bin/bash"]
