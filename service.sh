#!/system/bin/sh
MODDIR="${0%/*}"

while [ "$(getprop sys.boot_completed)" != "1" ]; do
    sleep 2
done

while ! pm path android >/dev/null 2>&1; do
    sleep 2
done

PKGS="com.android.hotwordenrollment.okgoogle com.android.hotwordenrollment.xgoogle"

enable_pkgs() {
    for pkg in $PKGS; do
        pm enable --user 0 "$pkg" >/dev/null 2>&1 || pm enable "$pkg" >/dev/null 2>&1
    done
}

sleep 5
enable_pkgs
sleep 15
enable_pkgs
