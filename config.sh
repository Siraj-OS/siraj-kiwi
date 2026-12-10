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
ANSI_COLOR="0;38;2;63;167;214"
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

#======================================
# Papirus Green Folders & Start Menu Branding
#--------------------------------------
if command -v papirus-folders >/dev/null 2>&1; then
	for ptheme in Papirus Papirus-Dark Papirus-Light; do
		if [ -d "/usr/share/icons/${ptheme}" ]; then
			papirus-folders -C green --theme "${ptheme}" || true
		fi
	done
fi

# Override start-here icons in Papirus themes so panel menu always shows Siraj branding
if [ -f /usr/share/icons/hicolor/scalable/apps/siraj-logo-icon.svg ]; then
	for ptheme in Papirus Papirus-Dark Papirus-Light; do
		if [ -d "/usr/share/icons/${ptheme}" ]; then
			for sz in 16x16 22x22 24x24 32x32 48x48 64x64; do
				if [ -d "/usr/share/icons/${ptheme}/${sz}/apps" ]; then
					for name in start-here start-here-kde start-here-kde-plasma start-here-fedora siraj-logo-icon; do
						cp -f --remove-destination /usr/share/icons/hicolor/scalable/apps/siraj-logo-icon.svg "/usr/share/icons/${ptheme}/${sz}/apps/${name}.svg" || true
					done
				fi
			done
			if command -v gtk-update-icon-cache >/dev/null 2>&1; then
				gtk-update-icon-cache -f -t "/usr/share/icons/${ptheme}" || true
			fi
		fi
	done
fi

#======================================
# Waterfox Default Extensions (policies.json + Offline XPIs)
#--------------------------------------
if command -v waterfox >/dev/null 2>&1; then
	wf_ext_dir="/usr/share/siraj/waterfox-extensions"
	mkdir -p "${wf_ext_dir}" /etc/waterfox/policies

	declare -A wf_addons=(
		["enhancerforyoutube@maximerf.addons.mozilla.org"]="enhancer-for-youtube"
		["uBlock0@raymondhill.net"]="ublock-origin"
		["info@haramblur.com"]="haramblur"
		["harammute@haram-mute.com"]="harammute"
		["sponsorBlocker@ajay.app"]="sponsorblock"
		["quran-tab@mohamedabusrea.com"]="quran-tab-original"
	)

	for guid in "${!wf_addons[@]}"; do
		slug="${wf_addons[$guid]}"
		xpi_file="${wf_ext_dir}/${guid}.xpi"
		if curl -fsSL -L "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi" -o "${xpi_file}"; then
			sed -i "s|https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi|file://${xpi_file}|g" /etc/waterfox/policies/policies.json
		fi
	done

	wf_bin=$(readlink -f "$(command -v waterfox)")
	wf_dir=$(dirname "${wf_bin}")
	for target_wf in "${wf_dir}" /opt/waterfox /usr/lib64/waterfox /usr/lib/waterfox; do
		if [ -d "${target_wf}" ]; then
			mkdir -p "${target_wf}/distribution"
			cp -f /etc/waterfox/policies/policies.json "${target_wf}/distribution/policies.json"
		fi
	done
fi

#======================================
# JetBrainsMono Nerd Font & Font Cache
#--------------------------------------
if [ ! -d /usr/share/fonts/jetbrains-mono-nerd-fonts ]; then
	mkdir -p /usr/share/fonts/jetbrains-mono-nerd-fonts
	if curl -fsSL -L "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" -o /tmp/JetBrainsMono.tar.xz; then
		tar -xf /tmp/JetBrainsMono.tar.xz -C /usr/share/fonts/jetbrains-mono-nerd-fonts/ || true
		rm -f /tmp/JetBrainsMono.tar.xz
	fi
fi
fc-cache -f || true

#======================================
# VSCodium (GitHub Releases) & Extensions
#--------------------------------------
if ! command -v codium >/dev/null 2>&1; then
	codium_arch=$(uname -m)
	codium_latest_url=$(curl -fsSL -o /dev/null -w '%{url_effective}' "https://github.com/VSCodium/vscodium/releases/latest" || true)
	codium_tag="${codium_latest_url##*/}"
	if [ -n "${codium_tag}" ]; then
		codium_rpm_path=$(curl -fsSL "https://github.com/VSCodium/vscodium/releases/expanded_assets/${codium_tag}" | grep -oE "/VSCodium/vscodium/releases/download/[^\" ]*el8\.${codium_arch}\.rpm" | head -n1 || true)
		if [ -z "${codium_rpm_path}" ]; then
			codium_rpm_url="https://github.com/VSCodium/vscodium/releases/download/${codium_tag}/codium-${codium_tag}-el8.${codium_arch}.rpm"
		else
			codium_rpm_url="https://github.com${codium_rpm_path}"
		fi
		if curl -fsSL -L "${codium_rpm_url}" -o /tmp/codium.rpm; then
			dnf5 -y install /tmp/codium.rpm || rpm -Uvh /tmp/codium.rpm || true
			rm -f /tmp/codium.rpm
		fi
	fi
fi

if command -v codium >/dev/null 2>&1; then
	mkdir -p /etc/skel/.vscode-oss/extensions /tmp/codium-skel
	for ext in \
		thang-nm.flow-icons \
		miguelsolorio.fluent-icons \
		enBonnet.green-night-theme
	do
		codium --no-sandbox --user-data-dir=/tmp/codium-skel --extensions-dir=/etc/skel/.vscode-oss/extensions --install-extension "${ext}" --force || true
	done
	rm -rf /tmp/codium-skel
fi
chmod -R a+rX /etc/skel
if [ -f /etc/skel/Desktop/siraj-calamares.desktop ]; then
	chmod 0755 /etc/skel/Desktop/siraj-calamares.desktop
fi
if [ -f /usr/share/applications/calamares.desktop ]; then
	sed -i 's|^Exec=.*|Exec=/usr/bin/siraj-calamares|' /usr/share/applications/calamares.desktop
	if ! grep -q '^NoDisplay=' /usr/share/applications/calamares.desktop; then
		echo 'NoDisplay=true' >> /usr/share/applications/calamares.desktop
	fi
fi
if [[ "$kiwi_profiles" == *"Disk"* ]]; then
	rm -rf /etc/calamares /usr/share/applications/siraj-calamares.desktop /etc/skel/Desktop/siraj-calamares.desktop
fi

#======================================
# Default Browser (Waterfox)
#--------------------------------------
if command -v xdg-settings >/dev/null 2>&1 && [ -f /usr/share/applications/waterfox.desktop ]; then
	xdg-settings set default-web-browser waterfox.desktop || true
fi

if command -v flatpak >/dev/null 2>&1; then
	flatpak remote-add --system --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
	flatpak remote-modify --system --no-filter flathub || true
	flatpak install --system --noninteractive --assumeyes flathub \
		org.kde.kwi \
		com.usebottles.bottles \
		org.telegram.desktop || true
	flatpak override --system org.kde.kwi --filesystem=xdg-config/kdeglobals:ro --filesystem=xdg-config/darklyrc:ro || true
	flatpak remote-add --system --if-not-exists artcraft-oci https://getartcraft.com/artcraft-oci.flatpakrepo || true
	flatpak install --system --noninteractive --assumeyes artcraft-oci ai.storyteller.artcraft-launcher || true
fi

# Hide Konsole launcher from app menu since Kwi is the default terminal
if [ -f /usr/share/applications/org.kde.konsole.desktop ]; then
	if grep -q '^NoDisplay=' /usr/share/applications/org.kde.konsole.desktop; then
		sed -i 's|^NoDisplay=.*|NoDisplay=true|' /usr/share/applications/org.kde.konsole.desktop
	else
		echo 'NoDisplay=true' >> /usr/share/applications/org.kde.konsole.desktop
	fi
fi

#======================================
# Finalization steps
#--------------------------------------
# Inhibit the ldconfig cache generation unit, see rhbz2348669
touch -r "/usr" "/etc/.updated" "/var/.updated"

exit 0
