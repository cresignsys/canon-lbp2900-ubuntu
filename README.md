# Canon LBP2900B on Ubuntu

A practical guide for installing and configuring the Canon LBP2900 / LBP2900B printer on Ubuntu using the community-maintained **captdriver** project.

> **Tested setup:** Ubuntu 26.04.1 LTS, 64-bit x86 (`x86_64`), Canon LBP2900B connected by USB.
>
> This is a community driver, not an official Canon driver and not endorsed by Canon. It worked in the tested setup, but compatibility with other Ubuntu releases and printer variants is not guaranteed.

## Why use captdriver?

The older Canon CAPT Linux driver may depend on legacy libraries that are unavailable or incompatible with newer Ubuntu releases. Do not force-install obsolete packages or create fake dependency packages to bypass these errors.

This guide uses the open-source [captdriver project](https://github.com/mounaiban/captdriver), which provides a CUPS filter and a printer PPD.

## How printing works

1. An application sends a print job to **CUPS**.
2. CUPS uses the printer's **PPD** to determine the print settings.
3. CUPS converts the document into raster data.
4. The `rastertocapt` filter converts the raster data for the CAPT printer.
5. The printer receives the job over USB.

The main components are:

- **CUPS:** the Linux printing service.
- **PPD:** describes the printer and its supported options to CUPS.
- **rastertocapt:** the filter that converts raster data for the printer.
- **USB device URI:** identifies the connected printer.

## Requirements

- Ubuntu 26.04.1 LTS 64-bit x86 (the tested environment).
- Canon LBP2900 or LBP2900B connected and powered on.
- Internet access to install build dependencies and retrieve captdriver.
- A user account with sudo privileges.

Check your system:

```bash
lsb_release -a
uname -m
```

The architecture command should report `x86_64`.

## Installation

### Option 1: use the installer script

Download `install_canon_lbp2900.sh` from this repository, then run:

```bash
chmod +x install_canon_lbp2900.sh
./install_canon_lbp2900.sh
```

The script installs build dependencies, enables CUPS, downloads and builds captdriver, installs the CUPS filter, detects the USB printer, and creates the CUPS queue.

### Option 2: install manually

#### 1. Install build dependencies

```bash
sudo apt update
sudo apt install -y \
  build-essential autoconf automake libtool pkg-config \
  libcups2-dev cups-filters ghostscript git
```

#### 2. Enable CUPS

```bash
sudo systemctl enable --now cups
systemctl status cups --no-pager
```

#### 3. Download the driver source

```bash
cd ~
git clone https://github.com/mounaiban/captdriver.git
cd captdriver
```

If you already cloned the repository, use `cd ~/captdriver` instead.

#### 4. Build captdriver

```bash
autoreconf -i
./configure
make
make ppd
```

The PPD used in this guide is:

```
ppd/CanonLBP-2900-3000.ppd
```

#### 5. Install the filter

```bash
sudo make install
FILTER_DIR="$(cups-config --serverbin)/filter"
sudo install -m 755 /usr/local/bin/rastertocapt "$FILTER_DIR/rastertocapt"
```

Check that the filter exists:

```bash
ls -l "$(cups-config --serverbin)/filter/rastertocapt"
```

#### 6. Detect the printer

Connect the printer, switch it on, and run:

```bash
lsusb
lpinfo -v
```

Look for a USB URI beginning with `usb://Canon/LBP2900`. The serial number in the URI can differ from one printer to another.

#### 7. Register the printer with CUPS

The following is an example only. Replace the URI with the exact URI reported by `lpinfo -v`:

```bash
sudo lpadmin -p Canon_LBP2900 \
  -E \
  -v 'usb://Canon/LBP2900?serial=YOUR_SERIAL_NUMBER' \
  -P ~/captdriver/ppd/CanonLBP-2900-3000.ppd

sudo lpoptions -d Canon_LBP2900
```

#### 8. Verify and print a test page

```bash
lpstat -t
lp -d Canon_LBP2900 /usr/share/cups/data/testprint
```

A successful setup should show the CUPS scheduler running and the `Canon_LBP2900` queue enabled and idle.

## After restarting Ubuntu

The CUPS queue and installed filter are stored on the system; they do not normally need to be installed again after a reboot.

Check the service and queue:

```bash
systemctl status cups --no-pager
lpstat -t
```

If needed, start CUPS:

```bash
sudo systemctl enable --now cups
```

## Troubleshooting

### Printer is not detected

- Check that the USB cable is connected.
- Switch the printer on.
- Run `lsusb` and `lpinfo -v` again.
- Try another USB port or cable if the device does not appear.

### CUPS is not running

```bash
sudo systemctl enable --now cups
```

### Queue is disabled

```bash
sudo cupsenable Canon_LBP2900
sudo cupsaccept Canon_LBP2900
lpstat -t
```

### Check CUPS errors

```bash
sudo journalctl -u cups -n 100 --no-pager
```

### Check the filter

```bash
ls -l "$(cups-config --serverbin)/filter/rastertocapt"
```

If the filter is missing, repeat the build and installation steps.

## Important notes

- This method was confirmed working on the tested Ubuntu 26.04.1 LTS 64-bit system. It may work on other compatible Ubuntu versions, but they have not been verified here.
- The installer detects the USB URI at runtime, so a different printer serial number should not need to be hard-coded.
- The script clones the current default branch of captdriver. For long-term reproducibility, record and use a specific upstream commit after validating it.
- CUPS may display a warning that traditional printer drivers/PPD-based queues are deprecated. The warning does not necessarily mean the queue will stop printing immediately, but future CUPS versions may change compatibility.
- Do not install the old Canon driver by forcing obsolete dependencies.
- Keep a copy of the installer and the captdriver source if you want to repeat the setup without relying on memory.

## Credits

The printer filter and PPD build process are provided by the community-maintained [mounaiban/captdriver](https://github.com/mounaiban/captdriver) project. Refer to that project's repository for its source code, license, and upstream documentation.

This repository documents a tested installation procedure; it does not claim ownership of the captdriver project.
