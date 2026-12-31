#!/bin/bash

PLUGIN_DIR="$CONFIG_DIR/plugins"
source "$PLUGIN_DIR/aerospace.sh"
source "$PLUGIN_DIR/icon_map_fn.sh"

umask 077
CACHE_DIR="${TMPDIR:-/tmp}/sketchybar-workspaces-$UID"
QUEUE_DIR="$CACHE_DIR/pending"
LOCK_FILE="$CACHE_DIR/lock"
mkdir -p "$QUEUE_DIR" || exit 1
shopt -s nullglob

# Every event leaves a request before waiting for the lock. lockf (macOS) sleeps
# in the kernel, not a polling loop, and releases the lock even after a crash.
if [ "${1:-}" != --locked ]; then
    request=event
    case "${SENDER:-forced}" in
        forced|system_woke) request=forced ;;
    esac
    mktemp "$QUEUE_DIR/$request.XXXXXX" >/dev/null || exit 1
    exec /usr/bin/lockf -k "$LOCK_FILE" /bin/bash "$0" --locked
fi

refresh_workspaces() {
    local windows focused sid app color cache_file value previous
    local labels=() values=() args=()

    # Query failure is not an empty workspace. Keep the last good display/cache.
    windows=$(aerospace list-windows --all --format '%{workspace}|%{app-name}') || return 1
    focused=$(aerospace list-workspaces --focused) || return 1
    [ -n "$focused" ] || return 1

    for sid in $BAR_WORKSPACES; do
        labels[$sid]=""
    done
    # Stable ordering avoids redraws caused only by a change in enumeration order.
    while IFS='|' read -r sid app; do
        case " $BAR_WORKSPACES " in
            *" $sid "*) ;;
            *) continue ;;
        esac
        [ -n "$app" ] || continue
        icon_map "$app"
        [ -n "${labels[$sid]}" ] || labels[$sid]=" "
        labels[$sid]+=" $icon_result"
    done < <(printf '%s\n' "$windows" | LC_ALL=C sort)

    for sid in $BAR_WORKSPACES; do
        color=0xffffffff
        [ "$sid" != "$focused" ] || color=0xffcba6f7
        value="$color|${labels[$sid]}"
        values[$sid]="$value"
        cache_file="$CACHE_DIR/space.$sid"
        previous=""
        [ ! -f "$cache_file" ] || previous=$(<"$cache_file")
        if $force || [ "$previous" != "$value" ]; then
            args+=(--set "space.$sid" "label=${labels[$sid]}"
                   "label.color=$color" "icon.color=$color")
        fi
    done

    if [ "${#args[@]}" -gt 0 ]; then
        sketchybar "${args[@]}" || return 1
        # Only remember values after the bar accepted the entire update.
        for sid in $BAR_WORKSPACES; do
            printf '%s' "${values[$sid]}" >"$CACHE_DIR/space.$sid"
        done
    fi
}

# Another worker may already have handled this request in its batch.
requests=("$QUEUE_DIR"/event.* "$QUEUE_DIR"/forced.*)
[ "${#requests[@]}" -gt 0 ] || exit 0

# Refresh immediately; requests already queued are handled together.
force=false
for request in "${requests[@]}"; do
    [[ "${request##*/}" != forced.* ]] || force=true
done
refresh_workspaces || exit 1
# Only consume the captured batch. Events received during the query are handled
# by the next lock holder, so the final close/move in a burst is never dropped.
rm -f "${requests[@]}"
