# shellcheck disable=SC2034,SC2154,SC2148

esc=$(printf '\033')
rd_nl=$(printf '\nx')
rd_nl=${rd_nl%x}

input_pid=
ticker_pid=
fifo=

cleanup() {
    trap - 0 INT TERM HUP

    [ -n "$input_pid" ]  && kill "$input_pid"  2> /dev/null
    [ -n "$ticker_pid" ] && kill "$ticker_pid" 2> /dev/null

    [ -n "$input_pid" ]  && wait "$input_pid"  2> /dev/null
    [ -n "$ticker_pid" ] && wait "$ticker_pid" 2> /dev/null

    exec 3<&-
    [ -n "$fifo" ] && rm -f "$fifo"

    restore_terminal
}

init_input() {
    stty -icanon -echo min 0 time 1
    printf "\033[?1049h"
    printf "\033[?25l"
    trap "cleanup" 0
    trap "exit 1" INT TERM HUP
}

init_fifo() {
    fifo="${TMPDIR:-/tmp}/tetris.$$"
    mkfifo -m 600 "$fifo"
}

input_proc() {
    trap - 0 INT TERM HUP
    exec 4> "$fifo"

    printf 'RI\n' >&4
    [ "$debug_tty" != "null" ] && printf "[READY] input ready!!!\n" | debug_log

    while :; do
        key=$(read_key)
        [ -n "$key" ] || continue
        printf "K%s\n" "$key" >&4
    done
}

gravity_proc() {
    trap - 0 INT TERM HUP
    exec 4> "$fifo"

    printf 'RG\n' >&4
    [ "$debug_tty" != "null" ] && printf "[READY] gravity ready!!!\n" | debug_log

    while :; do
        sleep 1
        printf "G\n" >&4
    done
}

wait_ready() {
    rd_in=0
    rd_tick=0
    rd_pending=

    while [ "$rd_in" -eq 0 ] || [ "$rd_tick" -eq 0 ]; do
        IFS= read -r rd_event <&3 || return 1

        case $rd_event in
            RI) rd_in=1 ;;
            RG) rd_tick=1 ;;
            *)  rd_pending="${rd_pending}${rd_event}${rd_nl}" ;;
        esac
    done

    [ "$debug_tty" != "null" ] && printf "[READY] unlink tmp fifo %s\n" "$fifo" | debug_log
    rm -f "$fifo" && fifo=
}

restore_terminal() {
    printf "\033[?1049l"
    printf "\033[?25h"
    stty sane 2> /dev/null
}

read_byte() {
    key=$(dd bs=1 count=1 2> /dev/null; printf x)
    key=${key%x}
}

read_ansi() {
    read_byte
    [ -z "$key" ] && return 1

    case $key in
        '[') SEQ='[' ;;
        *)   SEQ="$key"; return 0 ;;
    esac

    while :; do
        read_byte
        [ -z "$key" ] && return 1
        case $key in
            [0-?]|[\ -/]) SEQ="$SEQ$key" ;;
            [@-~])        SEQ="$SEQ$key"; return 0 ;;
            *)            return 1 ;;
        esac
    done
}

read_key() {
    key=

    read_byte
    if [ "$key" = "$esc" ]; then
        if read_ansi; then
            key="$esc$SEQ"
            [ "$debug_tty" != "null" ] && printf '[KEY] read ansi: \\e%s\n\n' "$SEQ" | debug_log
        else
            key=$esc
        fi
    fi

    printf "%s" "$key"
}

block_old() {
    old_ctrl_block_x=$ctrl_block_x
    old_ctrl_block_y=$ctrl_block_y
    old_ctrl_block_dir=$ctrl_block_dir
}

move_ctrl_block() {
    nx=$((ctrl_block_x + $1))
    if check_space "$nx" "$ctrl_block_y" "$ctrl_block_offset" "$ctrl_block_dir"; then
        block_old
        ctrl_block_x=$nx
        redraw_dot
        draw_ctrl_block
    fi
}

step_down() {
    update_ctrl_block_y
    redraw_dot
    draw_ctrl_block
}

hard_drop() {
    block_old

    while :; do
        ny=$((ctrl_block_y - 2))
        if check_space "$ctrl_block_x" "$ny" "$ctrl_block_offset" "$ctrl_block_dir"; then
            ctrl_block_y=$ny
        else
            if [ "$old_ctrl_block_y" -ne "$ctrl_block_y" ]; then
                redraw_dot
                draw_ctrl_block
            fi
            break
        fi
    done
}

rotate_ctrl_block() {
    case $ctrl_block_dir in
        0) cw=R; ccw=L ;;
        R) cw=2; ccw=0 ;;
        2) cw=L; ccw=R ;;
        L) cw=0; ccw=2 ;;
    esac

    if [ "$1" = "cw" ]; then
        dir=$cw
    else
        dir=$ccw
    fi

    if check_space "$ctrl_block_x" "$ctrl_block_y" "$ctrl_block_offset" "$dir"; then
        block_old
        ctrl_block_dir=$dir
        redraw_dot
        draw_ctrl_block
    fi
}

handle_input() {
    case $1 in
        "${esc}[D") move_ctrl_block -2 ;;
        "${esc}[C") move_ctrl_block 2 ;;
        "${esc}[B") step_down ;;
        ",")        move_ctrl_block -2 ;;
        "/")        move_ctrl_block 2 ;;
        ".")        step_down ;;
        " ")        hard_drop ;;
        x|X)        rotate_ctrl_block cw ;;
        z|Z)        rotate_ctrl_block ccw ;;
        q|Q)        exit 0 ;;
    esac
}

