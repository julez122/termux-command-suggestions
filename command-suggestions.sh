# Command Suggestions for Termux · 1.0.0 · Bash
# Made by julez122 (https://github.com/julez122)
# Run once with Bash and --install, or source this file from the end of ~/.bashrc.
# To apply edits now, run  source ~/.config/bash/command-suggestions.sh
# Type  myshortcuts  to browse, or  myshortcuts mir  to filter by name. This would show all aliases or functions matching the filter "mir".
# A complete tutorial is in the README.md file of this repository (https://github.com/julez122/termux-command-suggestions).

# ========================== SETTINGS ==========================

# Edit the copy in ~/.config/bash/ after installation.
SUGGEST_ENABLED=true    # false passes missing commands to the original handler
SUGGEST_USE_COLORS=true # false for plain text. Also respects NO_COLOR and pipes.

# ANSI 256-color numbers, 0 to 255. Try pink 205, peach 215 or mint 121.
SUGGEST_ALIAS_COLOR=183    # lavender
SUGGEST_FUNCTION_COLOR=117 # sky blue
SUGGEST_COMMAND_COLOR=114  # green for Termux command and package names

SUGGEST_SHOW_ALIASES=true
SUGGEST_SHOW_FUNCTIONS=true
SUGGEST_SHOW_PACKAGES=true                # false skips the Termux package lookup entirely
SUGGEST_HIDE_PACKAGES_ON_CLOSE_MATCH=true # one edit, at least 4 typed characters
SUGGEST_MAX_ALIASES=5                     # 0 to 99, affects typo hints only
SUGGEST_MAX_FUNCTIONS=5                   # 0 to 99, affects typo hints only
SUGGEST_MAX_DISTANCE=3                    # 1 to 5. Short inputs use a tighter limit.
SUGGEST_SHORT_EXPANSIONS=true             # sd -> st can also show stall when st exists
SUGGEST_EXCLUDE_PREFIXES=("_")            # hide internal helpers. Use () to clear.

# ======================= END OF SETTINGS =======================

# This branch only runs when executed as a script. Sourcing never edits files.
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then
    if [[ ${1-} != --install ]]; then
        printf 'Install with  bash %q --install\n' "$0"
        exit 0
    fi
    set -eu
    dir="$HOME/.config/bash"
    dest="$dir/command-suggestions.sh"
    rc="$HOME/.bashrc"
    hook='[[ -r "$HOME/.config/bash/command-suggestions.sh" ]] && source "$HOME/.config/bash/command-suggestions.sh"'
    umask 077
    mkdir -p -- "$dir"
    if [[ -e $dest || -L $dest ]]; then
        if [[ ! -f $dest || -L $dest ]] || ! cmp -s -- "$0" "$dest"; then
            printf 'Kept your existing file at %s. Rename it before reinstalling.\n' "$dest" >&2
            exit 1
        fi
    else
        cp -- "$0" "$dest"
    fi
    if [[ -e $rc && ! -f $rc ]] || [[ -L $rc && ! -e $rc ]]; then
        printf 'Cannot safely append to %s. No startup changes made.\n' "$rc" >&2
        exit 1
    fi
    if [[ -f $rc ]] && grep -Fqx -- "$hook" "$rc"; then
        printf 'Startup line already present.\n'
    else
        if [[ -f $rc ]]; then
            backup=$(mktemp "$HOME/.bashrc.before-suggestions.XXXXXX")
            cp -- "$rc" "$backup"
            printf 'Saved original startup file at %s\n' "$backup"
        fi
        printf '\n%s\n' "$hook" >>"$rc"
    fi
    printf 'Installed. Open a new Bash session and type myshortcuts.\n'
    exit 0
fi

# Leave scripts alone. Bash loads the interactive hook once per session.
[[ $- == *i* ]] || return 0

# Only clone the trusted function Bash already loaded. Never evaluate command
# input, aliases, arguments or output as code. Retain the same copy on reload.
if [[ ${__tcs_hook_installed-} != yes ]]; then
    if __tcs_original=$(declare -f command_not_found_handle); then
        builtin eval "__tcs_original_handler${__tcs_original#command_not_found_handle}"
    fi
    unset __tcs_original
    __tcs_hook_installed=yes
fi

__tcs_native() {
    if declare -F __tcs_original_handler >/dev/null; then
        __tcs_original_handler "$@"
    elif [[ -n ${PREFIX-} && -x $PREFIX/libexec/termux/command-not-found ]]; then
        "$PREFIX/libexec/termux/command-not-found" "$1"
    else
        printf 'bash: %q: command not found\n' "$1" >&2
        return 127
    fi
}

# These helpers fill local variables in their caller (Bash dynamic scope).
__tcs_palette() {
    alias_ink= function_ink= package_ink= reset=
    [[ $SUGGEST_USE_COLORS == true && -t 1 && -z ${NO_COLOR-} && ${TERM-} != dumb ]] || return 0
    local code key
    for key in alias_ink function_ink package_ink; do
        case $key in
        alias_ink) code=$SUGGEST_ALIAS_COLOR ;;
        function_ink) code=$SUGGEST_FUNCTION_COLOR ;;
        package_ink) code=$SUGGEST_COMMAND_COLOR ;;
        esac
        if [[ $code =~ ^[0-9]{1,3}$ ]] && ((10#$code <= 255)); then
            printf -v "$key" '\033[38;5;%sm' "$code"
        fi
    done
    reset=$'\033[0m'
}

__tcs_collect() {
    local kind name prefix
    local -a names
    for kind in Alias Function; do
        if [[ $kind == Alias ]]; then
            [[ $SUGGEST_SHOW_ALIASES == true ]] || continue
            mapfile -t names < <(builtin compgen -a)
        else
            [[ $SUGGEST_SHOW_FUNCTIONS == true ]] || continue
            mapfile -t names < <(builtin compgen -A function)
        fi
        for name in "${names[@]}"; do
            case $name in
            '' | __tcs_* | command_not_found_handle | myshortcuts | *[[:cntrl:]]*) continue ;;
            esac
            for prefix in "${SUGGEST_EXCLUDE_PREFIXES[@]}"; do
                [[ -n $prefix && $name == "$prefix"* ]] && continue 2
            done
            if [[ $kind == Function && $SUGGEST_SHOW_ALIASES == true ]] &&
                builtin alias -- "$name" &>/dev/null; then
                continue
            fi
            labels+=("$kind")
            shortcuts+=("$name")
        done
    done
}

__tcs_print() {
    local ink=$alias_ink
    [[ $1 == Function ]] && ink=$function_ink
    printf '  %-8s %s%s%s\n' "$1" "$ink" "$2" "$reset"
}

__tcs_browse() {
    local alias_ink function_ink package_ink reset i term=${1-} found=false
    local -a labels=() shortcuts=()
    __tcs_palette
    __tcs_collect
    for i in "${!shortcuts[@]}"; do
        [[ ${shortcuts[i],,} == *"${term,,}"* ]] || continue
        __tcs_print "${labels[i]}" "${shortcuts[i]}"
        found=true
    done
    [[ $found == true ]] || printf 'No matching shortcuts. Try alias to see all alias definitions.\n'
}

# Leave an existing command of the same name alone.
if ! type -t myshortcuts >/dev/null; then
    function myshortcuts { __tcs_browse "$@"; }
fi

# Restricted Damerau–Levenshtein (optimal string alignment).
# Adjacent swaps cost one edit. Stop as soon as a row exceeds the limit.
__tcs_distance() {
    local a=$1 b=$2 limit=$3 m n i j missing=0 start end best cost v alt x y last=
    local -a older=() prev=() row=()
    distance=$((limit + 1))
    m=${#a} n=${#b}
    ((m - n <= limit && n - m <= limit)) || return 0
    # A character missing from the entire target needs at least one edit.
    # This rejects most unrelated shortcuts before building any matrix rows.
    if ((m > limit)); then
        for ((i = 0; i < m; i++)); do
            if [[ $b != *"${a:i:1}"* ]]; then
                missing=$((missing + 1))
                ((missing <= limit)) || return 0
            fi
        done
    fi
    while [[ -n $a && -n $b && ${a:0:1} == "${b:0:1}" ]]; do
        a=${a:1} b=${b:1}
    done
    while [[ -n $a && -n $b && ${a: -1} == "${b: -1}" ]]; do
        a=${a%?} b=${b%?}
    done
    m=${#a} n=${#b}
    if ((m == 0 || n == 0)); then
        distance=$((m + n)); return 0
    fi
    for ((j = 0; j <= n; j++)); do prev[j]=$j; done
    for ((i = 1; i <= m; i++)); do
        x=${a:i-1:1}
        start=$((i > limit ? i - limit : 1))
        end=$((i + limit < n ? i + limit : n))
        row=([0]=$i)
        best=$i
        if ((start > 1)); then row[start - 1]=$((limit + 1)); fi
        for ((j = start; j <= end; j++)); do
            y=${b:j-1:1}
            cost=1
            [[ $x == "$y" ]] && cost=0
            v=$((prev[j - 1] + cost))
            ((row[j - 1] + 1 < v)) && v=$((row[j - 1] + 1))
            ((prev[j] + 1 < v)) && v=$((prev[j] + 1))
            if ((i > 1 && j > 1)) && [[ $last == "$y" && $x == "${b:j-2:1}" ]]; then
                alt=$((older[j - 2] + 1))
                ((alt < v)) && v=$alt
            fi
            row[j]=$v
            ((v < best)) && best=$v
        done
        ((best <= limit)) || return 0
        # Keep numeric indices intact when the band starts beyond column 1.
        for ((j = start; j <= end; j++)); do older[j - 1]=${prev[j - 1]}; done
        for ((j = start - 1; j <= end; j++)); do prev[j]=${row[j]}; done
        prev[end + 1]=$((limit + 1))
        last=$x
    done
    distance=${prev[n]}
}

# Format standard Termux lines, retaining repository suffixes and install hints.
__tcs_packages() {
    local native line cmd pkg suffix shown=false
    local sgr=$'\033''\[[0-9;]*m'
    local pair='^[[:space:]]*Command ([^[:space:]]+) in package ([^[:space:]]+)(.*)$'
    local install='^[[:space:]]*pkg install ([^,[:space:]]+)(.*)$'
    native=$(__tcs_native "$@" 2>&1) || :
    while IFS= read -r line; do
        while [[ $line =~ $sgr ]]; do line=${line/"${BASH_REMATCH[0]}"/}; done
        [[ -n $line ]] || continue
        if [[ $printed == true ]]; then
            case $line in
            "No command "*" found, did you mean:" | *"command not found") continue ;;
            esac
            [[ $shown == true ]] || printf '\n'
        fi
        shown=true
        if [[ $line =~ $pair ]]; then
            cmd=${BASH_REMATCH[1]} pkg=${BASH_REMATCH[2]} suffix=${BASH_REMATCH[3]}
            printf '  Command  %s%s%s in package %s%s%s%s\n' "$package_ink" "$cmd" "$reset" "$package_ink" "$pkg" "$reset" "$suffix"
        elif [[ $line =~ $install ]]; then
            printf '  pkg install %s%s%s%s\n' "$package_ink" "${BASH_REMATCH[1]}" "$reset" "${BASH_REMATCH[2]}"
        else
            printf '%s\n' "$line"
        fi
    done <<<"$native"
    [[ $printed == true || $shown == true ]] || printf 'bash: %q: command not found\n' "$1"
}

__tcs_suggest() {
    local query=$1 n=${#1} i j key rank distance limit=1 best=999 printed=false
    local alias_ink function_ink package_ink reset
    local ac=0 fc=0 ma=$SUGGEST_MAX_ALIASES mf=$SUGGEST_MAX_FUNCTIONS
    local -a labels=() shortcuts=() scores=() stems=()
    if [[ $query == *[[:cntrl:]]* ]] || ((n > 80 || n == 0)); then
        printf 'bash: %q: command not found\n' "$query"
        return 127
    fi
    [[ $ma =~ ^(0|[1-9][0-9]?)$ ]] || ma=5
    [[ $mf =~ ^(0|[1-9][0-9]?)$ ]] || mf=5
    if [[ $SUGGEST_MAX_DISTANCE =~ ^[1-5]$ ]]; then
        limit=$SUGGEST_MAX_DISTANCE
        if ((n <= 3)); then limit=1; elif ((n <= 6 && limit > 2)); then limit=2; fi
    fi
    __tcs_palette
    __tcs_collect
    for i in "${!shortcuts[@]}"; do
        key=${shortcuts[i]}
        [[ $key != "$query" ]] || continue
        __tcs_distance "${query,,}" "${key,,}" "$limit"
        ((distance <= limit)) || continue
        scores[i]=$distance
        if ((n == 2 && ${#key} == 2)) && [[ ${key:0:1} == "${query:0:1}" ]]; then
            stems+=("$key")
        fi
    done
    # Optionally include longer names for a matched short alias or function.
    if [[ $SUGGEST_SHORT_EXPANSIONS == true ]] && ((${#stems[@]})); then
        for i in "${!shortcuts[@]}"; do
            [[ -z ${scores[i]+x} ]] || continue
            key=${shortcuts[i]}
            ((${#key} > 2 && ${#key} <= 5)) || continue
            for j in "${stems[@]}"; do
                if [[ $key == "$j"* ]]; then
                    scores[i]=$((limit + 1)); break
                fi
            done
        done
    fi
    for ((rank = 0; rank <= limit + 1; rank++)); do
        for i in "${!scores[@]}"; do
            ((scores[i] == rank)) || continue
            if [[ ${labels[i]} == Alias ]]; then
                ((ac < ma)) || continue
                ac=$((ac + 1))
            else
                ((fc < mf)) || continue
                fc=$((fc + 1))
            fi
            if [[ $printed == false ]]; then
                printf 'No command %s found, did you mean:\n' "$query"
                printed=true
                best=$rank
            fi
            __tcs_print "${labels[i]}" "${shortcuts[i]}"
        done
    done
    if [[ $SUGGEST_SHOW_PACKAGES == true ]]; then
        if [[ $SUGGEST_HIDE_PACKAGES_ON_CLOSE_MATCH != true ]] || ((best > 1 || n < 4)); then
            __tcs_packages "$@"
        fi
    elif [[ $printed == false ]]; then
        printf 'bash: %q: command not found\n' "$query"
    fi
    return 127
}

command_not_found_handle() {
    if [[ $SUGGEST_ENABLED != true ]]; then
        __tcs_native "$@"
        return $?
    fi
    __tcs_suggest "$@" >&2
}
