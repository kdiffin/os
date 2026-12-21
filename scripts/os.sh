#!/usr/bin/env bash
# os: Unified CLI for Void Linux OS utilities, Bluetooth, themes, status, and apply scripts.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
REPO_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)"

show_help() {
    cat <<'EOF'
Usage: os <command> [args...]

Commands:
  status                 Show live system, power, audio, Bluetooth, Docker/k3d, and repo status
  fetch [args...]        Show system info via fastfetch
  bt [subcommand]        Show Bluetooth status or control Bluetooth (on|off|scan|devices|connect|disconnect|ctl)
  theme [mode]           Switch or check theme (dark|light|toggle|status)
  lock [args...]         Lock the screen (swaylock / i3lock)
  map [args...]          Start the Go system dependency map web app
  reconcile [args...]    Check symlinks, warn on drift, or --sync links & git (see 'os reconcile --help')
  apply <target>         Run an apply script (sway|emacs|power|login|sys|links)
  help                   Show this help
EOF
}

bt_usage() {
    cat <<'EOF'
Usage: os bt <subcommand>

Subcommands:
  status                 Show Bluetooth service, rfkill, power, and connected devices
  on                     Unblock Bluetooth rfkill and power on controller
  off                    Power off controller and block Bluetooth rfkill
  scan                   Scan for nearby devices for 10 seconds, then list devices
  devices                List known and connected Bluetooth devices
  connect <mac>          Connect to a Bluetooth device by MAC address
  disconnect [mac]       Disconnect a device (or the active device)
  ctl | tui              Open interactive bluetoothctl shell
EOF
}

bt_rfkill_set() {
    local action="$1"
    if ! command -v rfkill >/dev/null 2>&1; then
        echo "error: rfkill not found" >&2
        return 1
    fi
    if rfkill "$action" bluetooth 2>/dev/null; then
        return 0
    fi
    sudo rfkill "$action" bluetooth
}

bt_rfkill_summary() {
    if ! command -v rfkill >/dev/null 2>&1; then
        echo "unknown (rfkill missing)"
        return
    fi
    local out soft="no" hard="no"
    out="$(rfkill list bluetooth 2>/dev/null || true)"
    if [[ -z "$out" ]]; then
        echo "no bluetooth rfkill device"
        return
    fi
    grep -q "Soft blocked: yes" <<< "$out" && soft="yes"
    grep -q "Hard blocked: yes" <<< "$out" && hard="yes"
    echo "soft-blocked=${soft}, hard-blocked=${hard}"
}

bt_service_summary() {
    local enabled="disabled" running="stopped"
    [[ -e /var/service/bluetoothd ]] && enabled="enabled"
    pgrep -x bluetoothd >/dev/null 2>&1 && running="running"
    echo "${running} (${enabled})"
}

bt_power_summary() {
    if ! command -v bluetoothctl >/dev/null 2>&1; then
        echo "unknown (bluetoothctl missing)"
        return
    fi
    local info powered state
    info="$(bluetoothctl show 2>/dev/null || true)"
    if [[ -z "$info" ]]; then
        echo "no controller"
        return
    fi
    powered="$(awk '/Powered:/ {print $2; exit}' <<< "$info")"
    state="$(awk '/PowerState:/ {print $2; exit}' <<< "$info")"
    if [[ -n "$state" ]]; then
        echo "${powered:-unknown} (${state})"
    else
        echo "${powered:-unknown}"
    fi
}

bt_connected_list() {
    if ! command -v bluetoothctl >/dev/null 2>&1; then
        return
    fi
    bluetoothctl devices Connected 2>/dev/null | sed 's/^Device //' || true
}

bt_status() {
    local connected
    connected="$(bt_connected_list)"
    printf "Bluetooth\n"
    printf "  Service:   %s\n" "$(bt_service_summary)"
    printf "  rfkill:    %s\n" "$(bt_rfkill_summary)"
    printf "  Powered:   %s\n" "$(bt_power_summary)"
    if [[ -n "$connected" ]]; then
        printf "  Connected:\n"
        while IFS= read -r line; do
            [[ -n "$line" ]] && printf "    %s\n" "$line"
        done <<< "$connected"
    else
        printf "  Connected: none\n"
    fi
}

cmd_bt() {
    local sub="${1:-}"
    if [[ -z "$sub" || "$sub" == "help" || "$sub" == "-h" || "$sub" == "--help" ]]; then
        bt_status
        echo
        bt_usage
        return 0
    fi
    shift

    case "$sub" in
        status)
            bt_status
            ;;
        on)
            bt_rfkill_set unblock
            # Give BlueZ a moment to clear rfkill off-blocked state
            for _ in 1 2 3 4 5; do
                if ! bluetoothctl show 2>/dev/null | grep -q "PowerState: off-blocked"; then
                    break
                fi
                sleep 0.2
            done
            bluetoothctl power on
            bt_status
            ;;
        off)
            bluetoothctl power off >/dev/null 2>&1 || true
            bt_rfkill_set block
            bt_status
            ;;
        devices)
            local known connected
            known="$(bluetoothctl devices 2>/dev/null | sed 's/^Device //' || true)"
            connected="$(bt_connected_list)"
            echo "Known devices:"
            if [[ -n "$known" ]]; then
                sed 's/^/  /' <<< "$known"
            else
                echo "  none"
            fi
            echo "Connected devices:"
            if [[ -n "$connected" ]]; then
                sed 's/^/  /' <<< "$connected"
            else
                echo "  none"
            fi
            ;;
        scan)
            if ! bluetoothctl show 2>/dev/null | grep -q "Powered: yes"; then
                echo "Bluetooth is off. Run: os bt on" >&2
                return 1
            fi
            echo "Scanning for Bluetooth devices (10s)..."
            bluetoothctl --timeout 10 scan on
            echo
            echo "Devices:"
            local found
            found="$(bluetoothctl devices 2>/dev/null | sed 's/^Device //' || true)"
            if [[ -n "$found" ]]; then
                sed 's/^/  /' <<< "$found"
            else
                echo "  none"
            fi
            ;;
        connect)
            local mac="${1:-}"
            if [[ -z "$mac" ]]; then
                echo "Usage: os bt connect <mac>" >&2
                return 1
            fi
            bluetoothctl connect "$mac"
            ;;
        disconnect)
            local mac="${1:-}"
            if [[ -n "$mac" ]]; then
                bluetoothctl disconnect "$mac"
            else
                bluetoothctl disconnect
            fi
            ;;
        ctl|tui)
            exec bluetoothctl
            ;;
        *)
            echo "Unknown bt subcommand: $sub" >&2
            echo >&2
            bt_usage >&2
            return 1
            ;;
    esac
}

cmd_status() {
    local session="TTY"
    if [[ -n "${WAYLAND_DISPLAY:-}" ]]; then
        if pgrep -u "$(id -u)" -x sway >/dev/null 2>&1; then
            session="sway (Wayland: $WAYLAND_DISPLAY)"
        else
            session="Wayland ($WAYLAND_DISPLAY)"
        fi
    elif pgrep -u "$(id -u)" -x sway >/dev/null 2>&1; then
        session="sway (Wayland)"
    elif [[ -n "${DISPLAY:-}" ]]; then
        if pgrep -u "$(id -u)" -x i3 >/dev/null 2>&1; then
            session="i3 (X11: $DISPLAY)"
        else
            session="X11 ($DISPLAY)"
        fi
    elif pgrep -u "$(id -u)" -x i3 >/dev/null 2>&1; then
        session="i3 (X11)"
    fi

    local theme
    theme="$("$SCRIPTS_DIR/os-theme.sh" status 2>/dev/null || echo "unknown")"

    local bat_str="n/a" bat_dir=""
    for d in /sys/class/power_supply/BAT*; do
        [[ -d "$d" ]] && { bat_dir="$d"; break; }
    done
    if [[ -n "$bat_dir" ]]; then
        local cap="?" bstat="?" watts=""
        [[ -r "$bat_dir/capacity" ]] && read -r cap < "$bat_dir/capacity"
        [[ -r "$bat_dir/status" ]] && read -r bstat < "$bat_dir/status"
        if [[ -r "$bat_dir/power_now" ]]; then
            local uw
            read -r uw < "$bat_dir/power_now"
            if [[ "$uw" =~ ^[0-9]+$ && "$uw" -gt 0 ]]; then
                watts="$(awk -v uw="$uw" 'BEGIN { printf ", %.1fW", uw/1000000 }')"
            fi
        fi
        bat_str="${cap}% (${bstat}${watts})"
    fi

    local epp="n/a"
    if [[ -r /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference ]]; then
        read -r epp < /sys/devices/system/cpu/cpu0/cpufreq/energy_performance_preference
    fi

    local audio="n/a"
    if command -v pamixer >/dev/null 2>&1; then
        audio="$(pamixer --get-volume-human 2>/dev/null || echo "unavailable")"
    elif command -v wpctl >/dev/null 2>&1; then
        audio="$(wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null || echo "unavailable")"
    fi

    local bt_pow bt_conn bt_str
    bt_pow="$(bt_power_summary)"
    bt_conn="$(bt_connected_list)"
    if [[ -n "$bt_conn" ]]; then
        local bt_count
        bt_count="$(wc -l <<< "$bt_conn" | tr -d ' ')"
        bt_str="powered=${bt_pow}, connected=${bt_count}"
    else
        bt_str="powered=${bt_pow}, connected=0"
    fi

    local docker_str="stopped"
    if pgrep -x dockerd >/dev/null 2>&1; then
        local running_c
        if running_c="$(docker ps -q 2>/dev/null | wc -l | tr -d ' ')"; then
            docker_str="running (${running_c} containers)"
        else
            docker_str="running"
        fi
    fi

    local k3d_str="none"
    if command -v k3d >/dev/null 2>&1 && pgrep -x dockerd >/dev/null 2>&1; then
        local clusters
        clusters="$(k3d cluster list --no-headers 2>/dev/null | awk '{printf "%s%s(%s)", (NR>1?", ":""), $1, $2}' || true)"
        [[ -n "$clusters" ]] && k3d_str="$clusters"
    fi

    printf "Session:    %s\n" "$session"
    printf "Theme:      %s\n" "$theme"
    printf "Power:      %s | EPP: %s\n" "$bat_str" "$epp"
    printf "Audio:      %s\n" "$audio"
    printf "Bluetooth:  %s\n" "$bt_str"
    printf "Containers: docker %s | k3d: %s\n" "$docker_str" "$k3d_str"
    echo
    "$SCRIPTS_DIR/os-reconcile.sh" --status
}

cmd_fetch() {
    if ! command -v fastfetch >/dev/null 2>&1; then
        echo "fastfetch is not installed. Run: sudo xbps-install -Sy fastfetch" >&2
        return 1
    fi
    exec fastfetch "$@"
}

apply_usage() {
    cat <<'EOF'
Usage: os apply <target> [args...]

Targets:
  sway    Apply Sway/Wayland, PipeWire, Bluetooth, portals, emoji, VA-API, emacs-pgtk, greetd, and TLP
  emacs   Install emacs-pgtk + libvterm-devel and sync Doom Emacs
  power   Apply tuned TLP, thermald, and zramen power config
  login   Install and enable greetd + tuigreet boot login on VT7
  sys     Install Kubernetes, load-testing, RPC, and eBPF tools and verify docker
  links   Refresh all dotfile symlinks via bootstrap.sh --links
EOF
}

cmd_apply() {
    local target="${1:-}"
    if [[ -z "$target" || "$target" == "help" || "$target" == "-h" || "$target" == "--help" ]]; then
        apply_usage
        return 0
    fi
    shift

    case "$target" in
        links)
            exec "$REPO_DIR/bootstrap.sh" --links "$@"
            ;;
        sway|emacs|power|login|sys)
            exec "$SCRIPTS_DIR/os-${target}-apply.sh" "$@"
            ;;
        *)
            echo "Unknown apply target: $target" >&2
            echo >&2
            apply_usage >&2
            return 1
            ;;
    esac
}

cmd="${1:-help}"
[[ $# -gt 0 ]] && shift

case "$cmd" in
    help|-h|--help)
        show_help
        ;;
    status)
        cmd_status "$@"
        ;;
    fetch)
        cmd_fetch "$@"
        ;;
    bt)
        cmd_bt "$@"
        ;;
    theme)
        exec "$SCRIPTS_DIR/os-theme.sh" "$@"
        ;;
    lock)
        exec "$SCRIPTS_DIR/os-lock.sh" "$@"
        ;;
    map)
        exec "$SCRIPTS_DIR/os-map.sh" "$@"
        ;;
    reconcile)
        exec "$SCRIPTS_DIR/os-reconcile.sh" "$@"
        ;;
    apply)
        cmd_apply "$@"
        ;;
    *)
        echo "Unknown command: $cmd" >&2
        echo >&2
        show_help >&2
        exit 1
        ;;
esac
