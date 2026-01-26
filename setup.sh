#!/bin/bash
# 
# By pbburke
# For automating the setup of virtualbox (and eventually any?) vm guest tools
#

# Unofficial Bash strict mode
# http://redsymbol.net/articles/unofficial-bash-strict-mode/
set -euo pipefail
IFS=$'\n\t'

################################################################################################################################
# Edit these if necessary

# something for vbox version - parse it somehow, but allow manual setting? 
# other toggles - turn on/off certain checking?

################################################################################################################################

# Root check
if [ "$(id -u)" != 0 ]; then
    printf "Error - script must be run as root or with sudo\n"
    exit 1
fi

# Get OS distro and version
if [ -f /etc/os-release ]; then
    # freedesktop.org and systemd
    . /etc/os-release
    DISTRO=$NAME
    DISTRO_VERSION=$VERSION_ID
elif type lsb_release >/dev/null 2>&1; then
    # linuxbase.org
    DISTRO=$(lsb_release -si)
    DISTRO_VERSION=$(lsb_release -sr)
elif [ -f /etc/lsb-release ]; then
    # For some versions of Debian/Ubuntu without lsb_release command
    . /etc/lsb-release
    DISTRO=$DISTRIB_ID
    DISTRO_VERSION=$DISTRIB_RELEASE
elif [ -f /etc/debian_version ]; then
    # Older Debian/Ubuntu/etc.
    DISTRO=Debian
    DISTRO_VERSION=$(cat /etc/debian_version)
# todo: parse for older redhats (probably only <=6 wouldn't have os-release?)
# elif [ -f /etc/redhat-release ]; then
else
    # Fall back to uname
    DISTRO=$(uname -s)
    DISTRO_VERSION=$(uname -r)
fi

# secure boot check 
SECUREBOOT=false

# virtualbox version check

#
# main setup
#

# install prereqs

if [ "$DISTRO" == "Fedora Linux" ] || [ "$DISTRO" == "Red Hat Enterprise Linux" ]; then
    dnf install kernel-devel kernel-headers wget -y
fi

# todo: have this able to pick vbox version and such
wget https://download.virtualbox.org/virtualbox/7.2.4/VBoxGuestAdditions_7.2.4.iso

# mount iso
mount VBoxGuestAdditions_7.2.4.iso /mnt 

# run VBoxLinuxAdditions.run
/mnt/VBoxLinuxAdditions.run

#
# post setup
#

if $SECUREBOOT; then
    # do the secure boot stuff if secure boot
    mkdir -p /var/lib/shim-signed/mok
    openssl req -nodes -new -x509 -newkey rsa:2048 -outform DER -addtext "extendedKeyUsage=codeSigning" -keyout /var/lib/shim-signed/mok/MOK.der
    mokutil --import /var/lib/shim-signed/mok/MOK.der
    # reboot and then 
    # todo: some kind of notification or automatic service start trick at the next boot to do 
    # /sbin/rcvboxadd setup
fi
