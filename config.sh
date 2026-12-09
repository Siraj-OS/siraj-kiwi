#!/bin/bash

set -euxo pipefail

#======================================
# Functions...
#--------------------------------------
test -f /.kconfig && . /.kconfig
test -f /.profile && . /.profile

#======================================
# Greeting...
#--------------------------------------
echo "Configure image: [$kiwi_iname]-[$kiwi_profiles]..."

#======================================
# Set SELinux booleans
#--------------------------------------
## Fixes KDE Plasma, see rhbz#2058657
setsebool -P selinuxuser_execmod 1

#======================================
# Clear machine specific configuration
#--------------------------------------
## Clear machine-id on pre generated images
rm -f /etc/machine-id
echo 'uninitialized' > /etc/machine-id
## Remove random seed, the newly installed instance should make its own
rm -f /var/lib/systemd/random-seed

#======================================
# Configure grub correctly
#--------------------------------------
## Works around issues with grub-bls
## See: https://github.com/OSInside/kiwi/issues/2198
echo "GRUB_DEFAULT=saved" >> /etc/default/grub
echo 'GRUB_DISTRIBUTOR="Siraj OS"' >> /etc/default/grub
echo "GRUB_DISABLE_SUBMENU=true" >> /etc/default/grub
echo "GRUB_DISABLE_RECOVERY=true" >> /etc/default/grub
if [[ "$kiwi_profiles" == *"Disk"* ]]; then
	## Write `menu_auto_hide=1` into grubenv to avoid displaying the grub menu on first boot
	grub2-editenv /boot/grub2/grubenv set menu_auto_hide=1 boot_indeterminate=1
fi

#======================================
# Resize root partition on first boot
#--------------------------------------
if [[ "$kiwi_profiles" == *"Disk"* ]]; then
	mkdir -p /etc/repart.d/
	cat > /etc/repart.d/50-root.conf << EOF
[Partition]
Type=root
EOF
fi

#======================================
# Delete & lock the root user password
#--------------------------------------
if [[ "$kiwi_profiles" == *"Disk"* ]] || [[ "$kiwi_profiles" == *"Live"* ]]; then
	passwd -d root
	passwd -l root
fi

#======================================
# Setup default services
#--------------------------------------
if [[ "$kiwi_profiles" == *"Live"* ]] && [[ "$kiwi_profiles" == *"KDE"* ]]; then
	echo 'livesys_session="kde"' > /etc/sysconfig/livesys
fi

#======================================
# Setup default target
#--------------------------------------
if [[ "$kiwi_profiles" == *"Desktop"* ]]; then
	systemctl set-default graphical.target
else
	systemctl set-default multi-user.target
fi

#======================================
# Setup architecture customizations
#--------------------------------------
if [[ "$kiwi_profiles" == *"Disk"* ]]; then
	installarch=$(uname -m)
	if [[ $installarch == "aarch64" ]]; then
		cp -a /usr/share/uboot/rpi_arm64/u-boot.bin /boot/efi/rpi-u-boot.bin
	fi
fi

#======================================
# Siraj OS Identity, Locale & Flatpak
#--------------------------------------
cat > /usr/lib/os-release << 'OS_RELEASE_EOF'
NAME="Siraj OS"
VERSION="1.0 (Noor)"
ID=siraj
ID_LIKE=fedora
VERSION_ID=45
VERSION_CODENAME="Noor"
PRETTY_NAME="Siraj OS 1.0 (Noor)"
ANSI_COLOR="0;38;2;60;110;180"
LOGO=start-here-kde
CPE_NAME="cpe:/o:siraj-os:siraj:1.0"
DEFAULT_HOSTNAME="siraj"
HOME_URL="https://github.com/Siraj-OS"
DOCUMENTATION_URL="https://github.com/Siraj-OS"
SUPPORT_URL="https://github.com/Siraj-OS"
BUG_REPORT_URL="https://github.com/Siraj-OS"
VARIANT="KDE Plasma Desktop Edition"
VARIANT_ID=kde
OS_RELEASE_EOF
ln -sf ../usr/lib/os-release /etc/os-release

echo "Siraj OS release 1.0 (Noor)" > /usr/lib/fedora-release
ln -sf ../usr/lib/fedora-release /etc/fedora-release
ln -sf fedora-release /etc/system-release

cat > /usr/lib/issue << 'ISSUE_EOF'
\S
Kernel \r on \m (\l)

ISSUE_EOF
ln -sf ../usr/lib/issue /etc/issue

cp /usr/lib/issue /usr/lib/issue.net
ln -sf ../usr/lib/issue.net /etc/issue.net

echo "siraj" > /etc/hostname

cat > /etc/locale.conf << 'LOCALE_EOF'
LANG=ar_EG.UTF-8
LC_NUMERIC=en_US.UTF-8
LC_MONETARY=en_US.UTF-8
LC_MEASUREMENT=en_US.UTF-8
LOCALE_EOF

if command -v flatpak >/dev/null 2>&1; then
	flatpak remote-add --system --if-not-exists artcraft-oci https://getartcraft.com/artcraft-oci.flatpakrepo || true
fi

#======================================
# Finalization steps
#--------------------------------------
# Inhibit the ldconfig cache generation unit, see rhbz2348669
touch -r "/usr" "/etc/.updated" "/var/.updated"

exit 0
