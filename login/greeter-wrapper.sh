#!/bin/sh
# Lumen LightDM greeter startup wrapper.
# Does not modify the Lumen greeter theme; it only keeps the boot frame on
# screen behind the WebKit view until the theme paints its first frame.
set -eu

export HOME=/var/lib/lightdm
export XDG_CONFIG_HOME=/var/lib/lightdm/.config
LD_PRELOAD="/usr/local/lib/lumen-greeter-transparent.so${LD_PRELOAD:+:$LD_PRELOAD}"
export LD_PRELOAD

exec "$@"
