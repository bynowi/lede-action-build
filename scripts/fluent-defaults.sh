#!/bin/sh
set -e
uci set luci.main.mediaurlbase='/luci-static/fluent'
uci commit luci
