#!/bin/bash

set -e

sudo apt update
sudo apt install -y \
    git build-essential fakeroot libncurses-dev libssl-dev ccache \
    dfu-util u-boot-tools device-tree-compiler mtools \
    bc python3 cpio zip unzip rsync file wget \
    libtinfo6 bison flex libmpc-dev libgmp-dev libmpfr-dev \
    libelf-dev libfl-dev libfl2 usbutils libzstd-dev zlib1g-dev

export WORK_DIR="$HOME/antsdr-build"
export TOOLCHAIN_DIR="$HOME/toolchains"
export CROSS_COMPILE=arm-linux-gnueabihf-
export TARGET=ant

mkdir -p "$TOOLCHAIN_DIR" "$WORK_DIR"

TOOLCHAIN_FILE="$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf.tar.xz"
if [ ! -f "$TOOLCHAIN_FILE" ]; then
    wget -q -O "$TOOLCHAIN_FILE" \
        https://releases.linaro.org/components/toolchain/binaries/7.3-2018.05/arm-linux-gnueabihf/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf.tar.xz
fi

if [ ! -d "$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf" ]; then
    tar -xf "$TOOLCHAIN_FILE" -C "$TOOLCHAIN_DIR"
fi

export PATH="$PATH:$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf/bin"

if ! which arm-linux-gnueabihf-gcc >/dev/null; then
    echo "Ошибка: кросс-компилятор не найден"
    exit 1
fi

cd "$WORK_DIR"
if [ ! -d "antsdr-fw-patch" ]; then
    git clone -b v0.39 --recursive https://github.com/MicroPhase/antsdr-fw-patch.git
fi

cd antsdr-fw-patch

if [ ! -f "patch-applied-$TARGET" ]; then
    sh patch.sh "$TARGET"
    touch "patch-applied-$TARGET"
fi

sed -i 's/^rm -f/# rm -f/' plutosdr-fw/Makefile
sed -i 's/^rm -rf build/# rm -rf build/' plutosdr-fw/Makefile

cd plutosdr-fw
make

cp build/ant.dfu build/uboot-env.dfu build/antsdr-fw-v0.39-dirty.zip "$OLDPWD/"

echo "✅ Сборка завершена. Файлы прошивки скопированы в текущую директорию."
