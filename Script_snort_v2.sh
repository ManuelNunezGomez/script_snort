#!/bin/bash
# Script para instalar Snort 3 y sus dependencias en Debian 13
set -e # Detener el script si algun comando falla

if [ "$(id -u)" -ne 0 ]; then
    echo "Ejecuta el script con sudo: sudo bash $0"
    exit 1
fi

echo "Actualizando el sistema..."
apt update && apt upgrade -y

echo "Instalando dependencias necesarias..."
apt install -y build-essential cmake git autoconf automake libtool pkg-config \
    libpcap-dev libpcre2-dev libdumbnet-dev bison flex zlib1g-dev \
    libluajit-5.1-dev libssl-dev libhwloc-dev liblzma-dev \
    libunwind-dev uuid-dev ca-certificates

echo "Creando carpeta temporal para los ficheros..."
mkdir -p /usr/src/snort_src
cd /usr/src/snort_src

echo "Descargando y compilando DAQ 3..."
git clone --depth 1 --branch v3.0.29 https://github.com/snort3/libdaq.git
cd libdaq
./bootstrap
./configure
make -j "$(nproc)"
make install
ldconfig

cd /usr/src/snort_src
echo "Descargando y compilando Snort 3..."
git clone --depth 1 --branch 3.13.2.0 https://github.com/snort3/snort3.git
cd snort3
./configure_cmake.sh --prefix=/usr/local
cmake --build build -j "$(nproc)"
cmake --install build

cd /usr/src/snort_src
echo "Ejecutando ldconfig para actualizar bibliotecas..."
ldconfig

echo "Verificando instalacion de Snort..."
/usr/local/bin/snort -V

echo "Instalacion completada."
echo "Creacion de grupos y usuarios de snort..."
getent group snort >/dev/null || groupadd -r snort
id snort >/dev/null 2>&1 || useradd snort -r -s /usr/sbin/nologin -c SNORT_IDS -g snort

echo "Creacion de carpetas..."
mkdir -p /etc/snort/rules
mkdir -p /var/log/snort
touch /etc/snort/rules/white_list.rules /etc/snort/rules/black_list.rules /etc/snort/rules/local.rules

echo "Configurando los privilegios correspondientes..."
chmod -R 750 /etc/snort
chmod -R 750 /var/log/snort
chown -R root:snort /etc/snort
chown -R snort:snort /var/log/snort

echo "Copiando ficheros de configuracion..."
cp /usr/src/snort_src/snort3/lua/snort.lua /etc/snort/snort.lua
chown root:snort /etc/snort/snort.lua
chmod 640 /etc/snort/snort.lua

echo "Verificando configuracion de Snort 3..."
/usr/local/bin/snort -c /etc/snort/snort.lua -T

echo "Snort 3 instalado correctamente."
