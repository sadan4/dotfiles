if ! /run/wrappers/bin/sudo -n "$1"; then
	echo "boot-single-gpu.sh failed, back to the login screen in 10s"
	sleep 10
	exit 1
fi
while state="$(systemctl show -P ActiveState macos-vm)" \
	&& [[ "$state" != inactive && "$state" != failed ]]; do
	sleep 2
done
