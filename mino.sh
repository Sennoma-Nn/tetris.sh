# shellcheck disable=SC2148,SC2034,SC2154

block_type="ZSTLJOI"
esc=$(printf '\033')

get_random_mino() {
    n=$(od -An -N1 -tu1 /dev/urandom | tr -d ' \n')
    block=$(echo "$block_type" | cut -c $((n % 7 + 1)))
    echo "$block"
}

mino_info() {
    # 1. Size : 2. Spawn : 3. Center offset : 4. Color : 5. Block name
    case $1 in
        Z) mi_info="3:38,10:-2,+2;+0,+2;+0,+0;+2,+0:6:Z" ;;
        S) mi_info="3:38,10:+2,+2;+0,+2;+0,+0;-2,+0:2:S" ;;
        T) mi_info="3:40,10:-2,+0;+0,+0;+2,+0;+0,-2:3:T" ;;
        L) mi_info="3:40,10:-2,-2;-2,+0;+0,+0;+2,+0:5:L" ;;
        J) mi_info="3:40,10:-2,+0;+0,+0;+2,+0;+2,-2:7:J" ;;

        O) mi_info="2:39,11:-1,+1;+1,+1;-1,-1;+1,-1:4:O" ;;
        I) mi_info="4:39,11:-3,+1;-1,+1;+1,+1;+3,+1:1:I" ;;

        *) return 1 ;;
    esac
}

get_mino_info() {
    mino_info "$1" || {
        [ "$debug_tty" != "null" ] && echo "UNKNOWN BLOCK: $1" | debug_log -e
        return 1
    }

    printf '%s\n' "$mi_info"
}

change_dir() {
    cd_block=$1
    cd_direction=$2

    IFS=';' read -r cd_coord1 cd_coord2 cd_coord3 cd_coord4 << EOF
$cd_block
EOF

    cd_r=""
    for cd_coord in "$cd_coord1" "$cd_coord2" "$cd_coord3" "$cd_coord4"; do
        IFS=',' read -r cd_x cd_y << EOF
$cd_coord
EOF

        case $cd_direction in
            0) cd_nx=$cd_x; cd_ny=$cd_y ;;
            R)
                cd_nx=$cd_y
                case $cd_x in
                    +*) cd_ny="-${cd_x#+}" ;;
                    -*) cd_ny="+${cd_x#-}" ;;
                esac
                ;;
            2)
                case $cd_x in
                    +*) cd_nx="-${cd_x#+}" ;;
                    -*) cd_nx="+${cd_x#-}" ;;
                esac

                case $cd_y in
                    +*) cd_ny="-${cd_y#+}" ;;
                    -*) cd_ny="+${cd_y#-}" ;;
                esac
                ;;
            L)
                case $cd_y in
                    +*) cd_nx="-${cd_y#+}" ;;
                    -*) cd_nx="+${cd_y#-}" ;;
                esac
                cd_ny=$cd_x
                ;;
            *) [ "$debug_tty" != "null" ] && echo UNKNOWN DIRECTION: "$cd_direction" | debug_log -e; return 1 ;;
        esac

        if [ "$cd_nx" = "-0" ] || [ "$cd_nx" = "+0" ]; then
            cd_nx="+0"
        fi
        if [ "$cd_ny" = "-0" ] || [ "$cd_ny" = "+0" ]; then
            cd_ny="+0"
        fi

        if [ -n "$cd_r" ]; then
            cd_r="$cd_r;$cd_nx,$cd_ny"
        else
            cd_r="$cd_nx,$cd_ny"
        fi
    done

    block_coords=$cd_r
}

get_mino_color() {
    mino_info "$1" || return 1

    mi_rest=${mi_info#*:}
    mi_rest=${mi_rest#*:}
    mi_rest=${mi_rest#*:}
    mi_code=${mi_rest%%:*}

    mi_color="${esc}[3${mi_code}m${esc}[4${mi_code}m"
}
