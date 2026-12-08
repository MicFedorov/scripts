#!/bin/bash
# Change to `ash` if running on OpenWrt.

if [ "$(id -u)" -ne 0 ]; then
	echo "Usage: sudo $0"
	exit 1
fi

need_reboot=0
cur_kernel=$(uname -r)

if   command -v dnf 	>/dev/null 2>&1; then
	echo "Using DNF (alma|rhel|fedora|centos|rocky)"
	dnf update -y
	if command -v needs-restarting 	>/dev/null 2>%1; then
		if ! needs-restarting -r	>/dev/null 2>%1; then
			need_reboot=1
		fi
	else
		last_kernel=$(rpm -q --last kernel-core 2>/dev/null | head -1 | awk '{print $1}' | sed 's/^kernel-core-//')
		if [ -n "$last_kernel" ] &&
		   [ "$cur_kernel" != "$last_kernel" ]; then
			need_reboot=1
		fi
	fi
elif command -v apt 	>/dev/null 2>&1; then
	echo "Using APT (ubuntu|debian)"
	apt update
	apt upgrade -y
	if [ -f /var/run/reboot-required ]; then
		need_reboot=1
	fi
elif command -v apk 	>/dev/null 2>&1; then
	echo "Using APK (openwrt >24)"
	apk update
	apk upgrade
	last_kernel=$(apk info -v 2>/dev/null | grep -E '^kernel(-[0-9]|:)' | head -1 | sed 's/^kernel[-:]*//' | awk -F'~' '{print $1}')
	if [ -n "$last_kernel" ] &&
	   [ "$cur_kernel" != "$last_kernel" ]; then
		need_reboot=1
	fi
elif command -v opkg 	>/dev/null 2>&1; then
	echo "Using OPKG (openwrt <24)"
	opkg update
	opkg list-upgradable 2>/dev/null | grep -v 'Multiple packages' | cut -f 1 -d ' ' | xargs -r opkg upgrade
	last_kernel=$(opkg list-installed 2>/dev/null | awk '$1 ~ /^kernel/ {print $3; exit}' | awk -F'-' '{print $1}')
	if [ -n "$last_kernel" ] &&
	   [ "$cur_kernel" != "$last_kernel" ]; then
		need_reboot=1
	fi
else
	echo "Unknow distributiv"
fi
if [ "$need_reboot" -eq 1 ]; then
	echo "Need reboot!"
else
	echo "Well done."
fi
