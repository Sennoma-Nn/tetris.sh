#!/bin/sh

debug_tty="null"
# debug_tty="pts/17"

for arg in "$@"; do
    case $arg in
        -d=*) debug_tty="${arg#*=}" ;;
        *)    break;;
    esac
done

debug_log() {
    [ "$debug_tty" = "null" ] && return 0

    file_name="/dev/$debug_tty"

    if [ -z "$file_name" ]; then
        return 1
    fi

    while [ $# -gt 0 ]; do
        case $1 in
            -w) printf "\033[33m" > "$file_name"; shift ;;
            -e) printf "\033[31m" > "$file_name"; shift ;;
            *)  break;;
        esac
    done

    {
        printf "%s " "$(date "+%H:%M:%S")"
        cat
        printf "\033[0m"
    } > "$file_name"
}