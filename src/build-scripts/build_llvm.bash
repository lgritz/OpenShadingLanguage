#!/usr/bin/env bash

# Utility script to download and install pre-built LLVM & clang binaries
#
# Copyright Contributors to the Open Shading Language project.
# SPDX-License-Identifier: BSD-3-Clause
# https://github.com/AcademySoftwareFoundation/OpenShadingLanguage

# Exit the whole script if any command fails.
set -ex

echo "Installing LLVM"
uname

if [[ `uname` == "Darwin" ]] ; then
    # 20.1.7 is the newest llvm.org release with an x86_64 macOS binary.
    : ${LLVM_VERSION:=20.1.7}
else
    : ${LLVM_VERSION:=18.1.8}
fi
: ${LLVM_INSTALL_DIR:=${PWD}/llvm-install}
mkdir -p $LLVM_INSTALL_DIR || true
LLVM_MAJOR_VERSION=${LLVM_VERSION%%.*}

if [[ `uname` == "Linux" ]] ; then
    : ${LLVM_DISTRO_NAME:=ubuntu-18.04}
    LLVMTAR=clang+llvm-${LLVM_VERSION}-x86_64-linux-gnu-${LLVM_DISTRO_NAME}.tar.xz
elif [[ `uname` == "Darwin" ]] ; then
    if [[ $LLVM_MAJOR_VERSION -ge 19 ]] ; then
        if [[ `uname -m` == "arm64" ]] ; then
            LLVMTAR=LLVM-${LLVM_VERSION}-macOS-ARM64.tar.xz
        else
            LLVMTAR=LLVM-${LLVM_VERSION}-macOS-X64.tar.xz
        fi
    else
        # Older releases have an irregular OS suffix, such as "darwin",
        # "darwin21.0", or "macos11", so it must be given for some versions.
        : ${LLVM_DISTRO_NAME:=darwin}
        LLVMTAR=clang+llvm-${LLVM_VERSION}-`uname -m`-apple-${LLVM_DISTRO_NAME}.tar.xz
    fi
elif [[ `uname -s` == "Windows" || "${RUNNER_OS}" == "Windows" ]] ; then
    echo "Installing Windows LLVM"
    LLVMTAR=clang+llvm-${LLVM_VERSION}-x86_64-pc-windows-msvc.tar.xz
else
    echo Bad uname `uname`
fi

echo LLVMTAR = $LLVMTAR
curl --fail --retry 5 --retry-delay 10 --location https://github.com/llvm/llvm-project/releases/download/llvmorg-${LLVM_VERSION}/${LLVMTAR} -o $LLVMTAR
ls -l $LLVMTAR
mkdir -p llvm-extract
tar xf $LLVMTAR -C llvm-extract
rm -f $LLVMTAR
mv llvm-extract/*/* $LLVM_INSTALL_DIR
rm -rf llvm-extract

if [[ `uname` == "Darwin" && $LLVM_MAJOR_VERSION -ge 19 ]] ; then
    # These releases' static libraries are LTO bitcode, which the system
    # linker's own libLTO may be too old to read.
    export LDFLAGS="-Wl,-lto_library,${LLVM_INSTALL_DIR}/lib/libLTO.dylib ${LDFLAGS}"
fi

echo "Installed LLVM ${LLVM_VERSION} in ${LLVM_INSTALL_DIR}"
ls -a $LLVM_INSTALL_DIR || true
ls -a $LLVM_INSTALL_DIR/* || true
export LLVM_DIRECTORY=$LLVM_INSTALL_DIR
export PATH=${LLVM_INSTALL_DIR}/bin:$PATH
export LLVM_ROOT=${LLVM_INSTALL_DIR}
