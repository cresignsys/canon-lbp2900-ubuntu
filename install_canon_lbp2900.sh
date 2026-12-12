#!/usr/bin/env bash
set -Eeuo pipefail

echo "======================================"
echo " Canon LBP2900 / LBP2900B installer"
echo " Ubuntu 64-bit x86"
echo "======================================"

if [[ "$(uname -m)" != "x86_64" ]]; then
  echo "ERROR: This installer is intended for 64-bit x86 (x86_64) Ubuntu."
  exit 1
fi

if ! command -v apt-get >/dev/null 2>&1; then
  echo "ERROR: apt-get was not found. This script is intended for Ubuntu."
  exit 1
fi

echo "[1/7] Installing build dependencies..."
sudo apt-get update
sudo apt-get install -y \
  build-essential autoconf automake libtool pkg-config \
  libcups2-dev cups-filters ghostscript git

echo "[2/7] Enabling CUPS..."
sudo systemctl enable --now cups

echo "[3/7] Downloading captdriver..."
cd "$HOME"
if [[ ! -d "$HOME/captdriver/.git" ]]; then
  git clone https://github.com/mounaiban/captdriver.git
else
  echo "Existing captdriver Git repository found; using it."
fi
cd "$HOME/captdriver"

echo "[4/7] Building captdriver..."
autoreconf -i
./configure
make
make ppd

echo "[5/7] Installing the CUPS filter..."
sudo make install
FILTER_DIR="$(cups-config --serverbin)/filter"
sudo install -m 755 /usr/local/bin/rastertocapt "$FILTER_DIR/rastertocapt"

PPD="$HOME/captdriver/ppd/CanonLBP-2900-3000.ppd"
if [[ ! -f "$PPD" ]]; then
  echo "ERROR: PPD file not found: $PPD"
  exit 1
fi

echo "[6/7] Detecting the Canon USB printer..."
DEVICE_URI=""
for attempt in {1..5}; do
  DEVICE_URI="$(lpinfo -v | awk '/usb:\/\/Canon\/LBP2900/ {print $2; exit}')"
  [[ -n "$DEVICE_URI" ]] && break
  sleep 2
done

if [[ -z "$DEVICE_URI" ]]; then
  echo "ERROR: Canon LBP2900 USB printer not detected."
  echo "Check the USB cable, switch on the printer, and run: lpinfo -v"
  exit 1
fi
echo "Detected printer URI: $DEVICE_URI"

echo "[7/7] Creating the CUPS printer queue..."
sudo lpadmin -p Canon_LBP2900 -E -v "$DEVICE_URI" -P "$PPD"
sudo lpoptions -d Canon_LBP2900

echo
echo "======================================"
echo " INSTALLATION FINISHED"
echo "======================================"
lpstat -t
echo
echo "Print a test page with:"
echo "lp -d Canon_LBP2900 /usr/share/cups/data/testprint"
