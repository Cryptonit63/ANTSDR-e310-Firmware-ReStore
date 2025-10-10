#!/bin/bash

set -e

# === 1. Обновление и установка зависимостей ===
echo "Установка системных зависимостей..."
sudo apt update
sudo apt install -y \
    git build-essential fakeroot libncurses-dev libssl-dev ccache \
    dfu-util u-boot-tools device-tree-compiler mtools \
    bc python3 cpio zip unzip rsync file wget \
    libtinfo6 bison flex libmpc-dev libgmp-dev libmpfr-dev \
    libelf-dev libfl-dev libfl2 usbutils libzstd-dev zlib1g-dev

# === 2. Очистка PATH от Windows-путей с пробелами ===
# Сохраняем только безопасные Linux-пути
export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin:/usr/games:/usr/local/games:/snap/bin"

# === 3. Настройка переменных ===
export WORK_DIR="$HOME/antsdr-build"
export TOOLCHAIN_DIR="$HOME/toolchains"
export CROSS_COMPILE=arm-linux-gnueabihf-
export TARGET=ant  # Для E310

mkdir -p "$TOOLCHAIN_DIR" "$WORK_DIR"

# === 4. Установка Linaro GCC 7.3 ===
TOOLCHAIN_FILE="$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf.tar.xz"
if [ ! -f "$TOOLCHAIN_FILE" ]; then
    echo "Загрузка Linaro GCC..."
    wget -q -O "$TOOLCHAIN_FILE" \
        https://releases.linaro.org/components/toolchain/binaries/7.3-2018.05/arm-linux-gnueabihf/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf.tar.xz
fi

if [ ! -d "$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf" ]; then
    echo "Распаковка Linaro GCC..."
    tar -xf "$TOOLCHAIN_FILE" -C "$TOOLCHAIN_DIR"
fi

export PATH="$PATH:$TOOLCHAIN_DIR/gcc-linaro-7.3.1-2018.05-x86_64_arm-linux-gnueabihf/bin"

# Проверка
if ! which arm-linux-gnueabihf-gcc >/dev/null; then
    echo "Ошибка: кросс-компилятор не найден"
    exit 1
fi

# === 5. Клонирование и патчинг ===
cd "$WORK_DIR"
if [ ! -d "antsdr-fw-patch" ]; then
    git clone -b v0.39 --recursive https://github.com/MicroPhase/antsdr-fw-patch.git
fi

cd antsdr-fw-patch

if [ ! -f "patch-applied-$TARGET" ]; then
    echo "Применение патча..."
    sh patch.sh "$TARGET"
    touch "patch-applied-$TARGET"
fi

# === 6. Исправление Makefile: отключаем очистку build/ ===
sed -i 's/^rm -f/# rm -f/' plutosdr-fw/Makefile
sed -i 's/^rm -rf build/# rm -rf build/' plutosdr-fw/Makefile

# === 7. Сборка ===
echo "Запуск сборки..."
cd plutosdr-fw
make

# === 8. Копирование результатов в текущую директорию ===
SCRIPT_DIR="$(pwd)"
cp build/ant.dfu build/uboot-env.dfu build/antsdr-fw-v0.39-dirty.zip "$OLDPWD/"

echo ""
echo "✅ Сборка завершена!"
echo "Файлы прошивки скопированы в: $OLDPWD"
ls -lh ant.dfu uboot-env.dfu antsdr-fw-v0.39-dirty.zip
