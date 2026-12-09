# Build pins (advaya fork, `advaya-pin-9a096f1-a3`; SDK rows added in `-a6`)

Upstream jrtc-apps fetches some inputs unpinned at image build time. This fork pins
each one to the exact content our `-a1` build used (2026-12-06), so a rebuild fetches
the same bytes or fails.

| Input | Dockerfile(s) | Upstream fetch | Pin |
|---|---|---|---|
| Azure Linux base image | base | `azurelinux/base/core:3.0` (moving tag) | `@sha256:d0364d7a968b9f88631fd0c84b007339d9598b5fcdb2e9bfda0a8c898f7ba742` |
| libzmq | SRS-jbpf-zmq, SRS-ue-base | `git clone --depth 1` (master) | `46493370217ac135246617fa2f6ac819d8b61bfc` (`ARG LIBZMQ_COMMIT`, HEAD asserted) |
| czmq | SRS-jbpf-zmq, SRS-ue-base | `git clone --depth 1` (master) | `549762f7d003ed881d0c528ce097d0115ca90c2f` (`ARG CZMQ_COMMIT`, HEAD asserted) |
| DPDK 23.11 tarball | base | `wget`, no check | sha256 `64fa58fd…fd865` (no upstream checksum published; trust-on-first-use from our -a1 build) |
| gcc 11.4.0 tarball | SRS-ue-base | `wget`, no check | sha256 `3f2db222…a8dd9` (tarball verified against the GNU release GPG signature) |
| gcc prerequisites (gmp, mpfr, mpc, isl) | SRS-ue-base | `contrib/download_prerequisites` | already checked by gcc's own script (sha512 list in the gcc tarball) |
| Boost 1.83.0 tarball | SRS-ue-base | `wget`, no check | sha256 `c0685b68…07628` (matches boost.io's published sha256) |
| pip (mbedtls build scripts) | base | `pip install -r` with `>=` ranges | `pip-base.txt` constraints, full frozen set |
| pip (Scripts: pyaml, kubernetes) | SRS-jbpf | `pip install -r`, unversioned | `pip-scripts.txt` constraints, full frozen set |
| pip (codelet SDK: ctypesgen, nanopb requirements) | SRS-jbpf-sdk | `pip install ctypesgen` unversioned; `pip install -r` unversioned | `ctypesgen==1.1.1`; `pip-sdk.txt` constraints, full frozen set from the 2026-12-09 probe build (-a6) |
| jbpf_protobuf builder image | jbpf_protobuf `deploy/azurelinux.Dockerfile` | moving base tag; `pip3 install -r` unversioned | submodule at `advaya-pin-bd009ef-a2`: base `@sha256:d0364d7a…f7ba742`, `deploy/pins/pip-builder.txt` constraints (-a6) |
| `jbpf_protobuf_cli`, `jbpfp-azurelinux` images | SRS-jbpf-sdk, jbpf_protobuf_cli | `FROM …:latest` | built locally from the pinned submodule in the same `build_srs_jbpf_sdk.sh` run; no registry fetch |

**Not pinned:** `tdnf install` RPMs from the Azure Linux 3.0 repositories. They resolve to
the newest package versions available at build time.
