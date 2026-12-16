#!/usr/bin/env bash
# Ubuntu 24.04
set -euo pipefail
sudo apt-get update
sudo apt-get install -y build-essential bison clang llvm lld libclang-dev flex \
  g++-multilib gcc-multilib gawk gettext git libncurses-dev libssl-dev \
  python3 python3-setuptools python3-pyelftools python3-dev rsync swig unzip \
  zlib1g-dev file curl wget jq ca-certificates libelf-dev libfuse-dev \
  liblzma-dev libtool pkg-config subversion patch time xsltproc zip zstd \
  libgmp-dev libmpc-dev libmpfr-dev libyaml-dev libglib2.0-dev libffi-dev \
  autopoint binutils bzip2 device-tree-compiler dwarves ecj fastjar \
  intltool libreadline-dev libsqlite3-dev ninja-build p7zip-full util-linux
