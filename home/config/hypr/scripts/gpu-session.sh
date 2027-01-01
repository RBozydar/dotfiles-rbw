#!/bin/sh
set -eu

usage() {
	cat <<'EOF'
Usage: gpu-session.sh <amd|nvidia> [--check]

Start a UWSM-managed Hyprland session using GPUs identified by PCI address.
  amd       Radeon 610M only; leave NVIDIA available for compute/apps.
  nvidia    RTX 5090 renderer, with AMD outputs also available.
  --check   Print resolved devices without starting a session.

Examples (start from a TTY, or select the matching profile at login):
  gpu-session.sh amd --check
  gpu-session.sh amd
  gpu-session.sh nvidia
EOF
}

case "${1:-}" in
-h | --help)
	usage
	exit 0
	;;
amd | nvidia)
	profile=$1
	shift
	;;
*)
	usage >&2
	exit 2
	;;
esac
check=false
if [ "${1:-}" = "--check" ]; then
	check=true
	shift
fi
if [ "$#" -ne 0 ]; then
	usage >&2
	exit 2
fi

resolve_gpu() {
	address=$1
	if ! device=$(readlink -e "/dev/dri/by-path/pci-$address-card"); then
		printf 'gpu-session: GPU at PCI %s is unavailable; check /dev/dri/by-path.\n' "$address" >&2
		return 1
	fi
	printf '%s\n' "$device"
}

# Resolve symlinks first: the colons in PCI paths cannot appear in AQ_DRM_DEVICES.
amd_device=$(resolve_gpu 0000:16:00.0)
case "$profile" in
amd) AQ_DRM_DEVICES=$amd_device ;;
nvidia)
	nvidia_device=$(resolve_gpu 0000:01:00.0)
	AQ_DRM_DEVICES="$nvidia_device:$amd_device"
	;;
esac
RBW_GPU_PROFILE=$profile
export AQ_DRM_DEVICES RBW_GPU_PROFILE

if "$check"; then
	printf 'profile=%s\nAQ_DRM_DEVICES=%s\n' "$profile" "$AQ_DRM_DEVICES"
	exit 0
fi

# Keep the packaged start-hyprland watchdog and UWSM Hyprland integration.
# UWSM itself rejects starting a second graphical session.
exec uwsm start -e -D Hyprland hyprland.desktop
