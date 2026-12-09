# Siraj OS KIWI Image Descriptions

This repository contains the KIWI-NG image descriptions used to build **Siraj OS** ISO and disk images (`Siraj.kiwi`).

## Available Profiles

- `KDE-Desktop-Live`: Siraj OS KDE Plasma Desktop Live ISO
- `KDE-Desktop-Disk`: Siraj OS KDE Plasma Desktop Install Disk

## Image Build Quickstart

Install KIWI-NG and run a build:

```bash
sudo dnf --assumeyes install kiwi kiwi-systemdeps distribution-gpg-keys
sudo ./kiwi-build --kiwi-file=Siraj.kiwi --image-type=iso --image-profile=KDE-Desktop-Live --output-dir=./Siraj-ISO-Output
```

Or invoke `kiwi-ng` directly:

```bash
sudo kiwi-ng --type=iso --profile=KDE-Desktop-Live --kiwi-file=Siraj.kiwi system build --description ./ --target-dir ./Siraj-ISO-Output-build
```

## Licensing

This project is licensed under the GNU General Public License v3.0 or later. See [COPYING](COPYING).
