#!/bin/bash

# Shared by sketchybarrc and the event-driven workspace updater.
BAR_WORKSPACES="1 2 3 4 5 6"

workspace_icon() {
    case "$1" in
    1) echo "一" ;;
    2) echo "二" ;;
    3) echo "三" ;;
    4) echo "四" ;;
    5) echo "五" ;;
    6) echo "六" ;;
    *) echo "$1" ;;
    esac
}
