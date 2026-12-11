# shellcheck disable=SC2034,SC2154,SC2148

ten_zero="0000000000"

init_matrix() {
    row_template="$ten_zero"
    for i in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        eval "row${i}='$row_template'"
    done
}

row_char() {
    rc_v=$2
    rc_i=1
    while [ "$rc_i" -lt "$1" ]; do
        rc_v=${rc_v#?}
        rc_i=$((rc_i + 1))
    done
    cell_value=${rc_v%"${rc_v#?}"}
}

cell_is_zero() {
    eval "row=\$row$2"
    row_char "$1" "$row"
    [ "$cell_value" = "0" ]
}

get_cell() {
    eval "row=\$row$2"
    row_char "$1" "$row"
}

set_cell() {
    x=$1
    y=$2
    value=$3

    eval "row=\$row$y"

    sc_head=""
    sc_rest=$row
    sc_i=1
    while [ "$sc_i" -lt "$x" ]; do
        sc_head="$sc_head${sc_rest%"${sc_rest#?}"}"
        sc_rest=${sc_rest#?}
        sc_i=$((sc_i + 1))
    done

    sc_tail=${sc_rest#?}

    eval "row$y='${sc_head}${value}${sc_tail}'"
}

clear_lines() {
    lines_cleared=0
    lowest_cleared=0
    highest_row=0
    write=1

    for read in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
        eval "row=\$row$read"

        case $row in
            "$ten_zero") ;;
            *) highest_row=$read ;;
        esac

        case $row in
            *0*) ;;
            *)
                lines_cleared=$((lines_cleared + 1))
                [ "$lowest_cleared" -eq 0 ] && lowest_cleared=$read
                continue
                ;;
        esac

        if [ "$write" -ne "$read" ]; then
            eval "row$write='$row'"
        fi
        write=$((write + 1))
    done

    while [ "$write" -le 20 ]; do
        eval "row$write=$ten_zero"
        write=$((write + 1))
    done
}
