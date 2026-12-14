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
if command -v selinuxenabled >/dev/null 2>&1 && selinuxenabled; then
	setsebool -P selinuxuser_execmod 1 || true
fi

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
if [ -x /usr/libexec/siraj-apply-identity ]; then
	/usr/libexec/siraj-apply-identity || true
fi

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
if [ -x /usr/libexec/siraj-apply-icon-branding ]; then
	/usr/libexec/siraj-apply-icon-branding || true
fi

#======================================
# Waterfox Default Extensions (policies.json + Offline XPIs)
#--------------------------------------
if command -v waterfox >/dev/null 2>&1 && [ -f /etc/waterfox/policies/policies.json ]; then
	wf_ext_dir="/usr/share/siraj/waterfox-extensions"
	mkdir -p "${wf_ext_dir}" /etc/waterfox/policies

	declare -A wf_addons=(
		["enhancerforyoutube@maximerf.addons.mozilla.org"]="enhancer-for-youtube"
		["uBlock0@raymondhill.net"]="ublock-origin"
		["info@haramblur.com"]="haramblur"
		["harammute@haram-mute.com"]="harammute"
		["sponsorBlocker@ajay.app"]="sponsorblock"
		["quran-tab@mohamedabusrea.com"]="quran-tab-original"
		["{4df1496d-becb-4eb8-9f3e-08a52cf3dd6a}"]="the-wall-boycott-assistant"
	)

	for guid in "${!wf_addons[@]}"; do
		slug="${wf_addons[$guid]}"
		xpi_file="${wf_ext_dir}/${guid}.xpi"
		if curl -fsSL --proto =https -L "https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi" -o "${xpi_file}"; then
			sed -i "s|https://addons.mozilla.org/firefox/downloads/latest/${slug}/latest.xpi|file://${xpi_file}|g" /etc/waterfox/policies/policies.json
		fi
	done

	if [ -x /usr/libexec/siraj-sync-waterfox-policies ]; then
		/usr/libexec/siraj-sync-waterfox-policies || true
	fi
fi

#======================================
# JetBrainsMono Nerd Font & Font Cache
#--------------------------------------
if [ ! -d /usr/share/fonts/jetbrains-mono-nerd-fonts ]; then
	mkdir -p /usr/share/fonts/jetbrains-mono-nerd-fonts
	nerd_tmp=$(mktemp -d)
	if curl -fsSL --proto =https -L "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" -o "${nerd_tmp}/JetBrainsMono.tar.xz" && \
	   curl -fsSL --proto =https -L "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/SHA-256.txt" -o "${nerd_tmp}/SHA-256.txt"; then
		nerd_sha=$(grep -E '(^|[[:space:]*/])JetBrainsMono\.tar\.xz([[:space:]]|$)' "${nerd_tmp}/SHA-256.txt" | grep -oE '[0-9a-fA-F]{64}' | head -n1 || true)
		if [ -n "${nerd_sha}" ] && printf '%s  %s\n' "${nerd_sha}" "${nerd_tmp}/JetBrainsMono.tar.xz" | sha256sum -c -; then
			tar -xf "${nerd_tmp}/JetBrainsMono.tar.xz" -C /usr/share/fonts/jetbrains-mono-nerd-fonts/ || true
		fi
	fi
	rm -rf "${nerd_tmp}"
fi
fc-cache -f || true

#======================================
# VSCodium (GitHub Releases) & Extensions
#--------------------------------------
if ! command -v codium >/dev/null 2>&1; then
	codium_arch=$(uname -m)
	codium_latest_url=$(curl -fsSL --proto =https -o /dev/null -w '%{url_effective}' "https://github.com/VSCodium/vscodium/releases/latest" || true)
	codium_tag="${codium_latest_url##*/}"
	if [ -n "${codium_tag}" ]; then
		codium_rpm_path=$(curl -fsSL --proto =https "https://github.com/VSCodium/vscodium/releases/expanded_assets/${codium_tag}" | grep -oE "/VSCodium/vscodium/releases/download/[^\" ]*el8\.${codium_arch}\.rpm" | head -n1 || true)
		if [ -z "${codium_rpm_path}" ]; then
			codium_rpm_url="https://github.com/VSCodium/vscodium/releases/download/${codium_tag}/codium-${codium_tag}-el8.${codium_arch}.rpm"
		else
			codium_rpm_url="https://github.com${codium_rpm_path}"
		fi
		codium_tmp=$(mktemp -d)
		if curl -fsSL --proto =https -L "${codium_rpm_url}" -o "${codium_tmp}/codium.rpm" && \
		   curl -fsSL --proto =https -L "${codium_rpm_url}.sha256" -o "${codium_tmp}/codium.rpm.sha256"; then
			codium_sha=$(grep -oE '[0-9a-fA-F]{64}' "${codium_tmp}/codium.rpm.sha256" | head -n1 || true)
			if [ -n "${codium_sha}" ] && printf '%s  %s\n' "${codium_sha}" "${codium_tmp}/codium.rpm" | sha256sum -c -; then
				dnf5 -y install "${codium_tmp}/codium.rpm" || rpm -Uvh "${codium_tmp}/codium.rpm" || true
			fi
		fi
		rm -rf "${codium_tmp}"
	fi
fi

if command -v codium >/dev/null 2>&1; then
	codium_skel_tmp=$(mktemp -d)
	mkdir -p /etc/skel/.vscode-oss/extensions
	for ext in \
		thang-nm.flow-icons \
		miguelsolorio.fluent-icons \
		enBonnet.green-night-theme
	do
		codium --no-sandbox --user-data-dir="${codium_skel_tmp}" --extensions-dir=/etc/skel/.vscode-oss/extensions --install-extension "${ext}" --force || true
	done
	rm -rf "${codium_skel_tmp}"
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
		org.telegram.desktop \
		org.altaqwaa.Altaqwaa \
		org.nickvision.tubeconverter || true
	flatpak override --system org.kde.kwi --filesystem=xdg-config/kdeglobals:ro --filesystem=xdg-config/darklyrc:ro || true
	flatpak remote-add --system --if-not-exists artcraft-oci https://getartcraft.com/artcraft-oci.flatpakrepo || true
	flatpak install --system --noninteractive --assumeyes artcraft-oci ai.storyteller.artcraft-launcher || true

	# Drion Android Apps Support (verified against official signing fingerprint)
	if [ "$(uname -m)" = "x86_64" ]; then
		drion_work=$(mktemp -d)
		mkdir -m 700 "${drion_work}/gnupg"
		if curl -fsSL --proto =https "https://fp.drion.app/Drion.flatpakref" -o "${drion_work}/Drion.flatpakref"; then
			sed -n 's/^GPGKey=//p' "${drion_work}/Drion.flatpakref" | base64 -d > "${drion_work}/drion.gpg" || true
			drion_fpr=$(gpg --homedir "${drion_work}/gnupg" --batch --with-colons --show-keys "${drion_work}/drion.gpg" 2>/dev/null | \
				awk -F: '$1 == "pub" { pub++; want = 1; next } $1 == "fpr" && want { print $10; want = 0 } END { if (pub != 1) print "count:" pub }')
			if [ "${drion_fpr}" = "E2C3B86761891C0D75235727DEB3E84618086486" ]; then
				if flatpak remotes --system --columns=name | grep -qx drion; then
					flatpak remote-modify --system --gpg-import="${drion_work}/drion.gpg" --url="https://fp.drion.app/" drion || true
				else
					flatpak remote-add --system --gpg-import="${drion_work}/drion.gpg" drion "https://fp.drion.app/" || true
				fi
				flatpak install --system --noninteractive --assumeyes drion io.actinis.drion.launcher//stable || true
			fi
		fi
		rm -rf "${drion_work}"
	fi
fi

#======================================
# Thaura Desktop App (System-wide AppImage)
#--------------------------------------
thaura_arch=$(uname -m)
thaura_appimage=""
if [ "${thaura_arch}" = "x86_64" ]; then
	thaura_appimage="Thaura-latest.AppImage"
elif [ "${thaura_arch}" = "aarch64" ]; then
	thaura_appimage="Thaura-latest-arm64.AppImage"
fi
if [ -n "${thaura_appimage}" ]; then
	mkdir -p /opt/thaura /usr/share/icons/hicolor/256x256/apps /usr/share/applications
	if curl -fsSL --proto =https "https://thaura.ai/downloads/${thaura_appimage}" -o /opt/thaura/Thaura.AppImage; then
		chmod 0755 /opt/thaura/Thaura.AppImage
		curl -fsSL --proto =https "https://thaura.ai/downloads/thaura-icon.png" -o /usr/share/icons/hicolor/256x256/apps/thaura.png || true
		cat > /usr/bin/thaura << 'THAURA_BIN_EOF'
#!/bin/sh
if [ -e /dev/fuse ] && command -v fusermount3 >/dev/null 2>&1; then
	exec /opt/thaura/Thaura.AppImage "$@"
fi
exec /opt/thaura/Thaura.AppImage --appimage-extract-and-run "$@"
THAURA_BIN_EOF
		chmod 0755 /usr/bin/thaura
		cat > /usr/share/applications/thaura.desktop << 'THAURA_DESK_EOF'
[Desktop Entry]
Name=Thaura
Comment=Privacy-first AI desktop app
Exec=/usr/bin/thaura
Icon=thaura
Type=Application
Categories=Office;Science;Education;
StartupWMClass=Thaura
Terminal=false
THAURA_DESK_EOF
		update-desktop-database /usr/share/applications 2>/dev/null || true
		gtk-update-icon-cache -f -t /usr/share/icons/hicolor 2>/dev/null || true
	fi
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
