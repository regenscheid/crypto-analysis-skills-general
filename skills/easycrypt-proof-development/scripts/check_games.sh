#!/bin/sh
# Check the two game proofs and exercise their independent consumers.
set -eu

work=$(mktemp -d)
trap 'rm -rf "$work"' 0

check_sources() {
    pattern='(^|[^[:alnum:]_])(admit|admitted|axiom|axiomatized|pragma)([^[:alnum:]_]|$)'
    if grep -nE "$pattern" "$@"; then
        echo 'Found a proof admission, axiom or pragma in the project sources.' >&2
        exit 1
    else
        result=$?
        [ "$result" -eq 1 ] || exit "$result"
    fi
}

compile() {
    if easycrypt compile -no-eco -p Z3@4.13.4 "$@" 2>"$work/progress.log"; then
        return 0
    else
        result=$?
        cat "$work/progress.log" >&2
        return "$result"
    fi
}

check_pair() (
    cd "$1"
    check_sources "$2" "$3"
    compile "$2"
    compile -I . "$3"
)

case "$#" in
    0) scripts=$(CDPATH= cd "$(dirname "$0")" && pwd)
       assets="$scripts/../assets" ;;
    1) assets=$1 ;;
    2) case "$1" in
           --pad) check_pair "$2" PadHop.ec CheckPad.ec; exit ;;
           --birthday) check_pair "$2" AdaptiveBirthday.ec CheckBirthday.ec; exit ;;
           *) echo 'Expected --pad or --birthday.' >&2; exit 2 ;;
       esac ;;
    *) echo 'Usage: sh check_games.sh [ASSET_DIRECTORY] | --pad DIRECTORY | --birthday DIRECTORY' >&2
       exit 2 ;;
esac

easycrypt config > "$work/config"
sed -n '/^git-hash:/p' "$work/config"
why3 --version
echo 'Project proofs select Z3@4.13.4.'
mkdir "$work/clean" "$work/changed"
for file in PadHop.ec CheckPad.ec AdaptiveBirthday.ec CheckBirthday.ec PracticeGames.ec; do
    cp "$assets/$file" "$work/clean/"
done
check_pair "$work/clean" PadHop.ec CheckPad.ec
check_pair "$work/clean" AdaptiveBirthday.ec CheckBirthday.ec
(
    cd "$work/clean"
    check_sources PracticeGames.ec
    compile -I . PracticeGames.ec
)

# A control counts only when the checker fails inside the intended declaration.
check_change() (
    cd "$work/changed"
    source=$1 consumer=$2 original=$3 replacement=$4 target=$5 declaration=$6
    awk -v old="$original" -v new="$replacement" '
        { p = index($0, old)
          if (p) {
              matches++
              tail = substr($0, p + length(old))
              if (index(tail, old)) matches++
              $0 = substr($0, 1, p - 1) new tail
          }
          print
        }
        END { if (matches != 1) exit 1 }
    ' "$work/clean/$source" > "$source"
    cp "$work/clean/$consumer" .
    if [ "$target" = "$consumer" ]; then
        compile "$source"
    fi
    if easycrypt compile -no-eco -p Z3@4.13.4 -I . "$target" > "$work/rejection.log" 2>&1; then
        echo "Changed source unexpectedly passed $declaration." >&2
        exit 1
    else
        status=$?
    fi
    error=$(tr '\r' '\n' < "$work/rejection.log" | grep -F "[critical] [$target: line " || true)
    line=$(printf '%s\n' "$error" | sed -n 's/.*: line \([0-9][0-9]*\) .*/\1/p')
    if [ "$status" -ne 1 ] || ! awk -v line="$line" -v wanted="$declaration" '
        $1 == "lemma" || $1 == "equiv" { active = $2 }
        NR == line { matched = active == wanted }
        END { exit !matched }
    ' "$target"; then
        cat "$work/rejection.log" >&2
        exit 1
    fi
    case "$error" in
        *'cannot prove goal'*|*'cannot close goals'*|*'the given proof-term proves'*) ;;
        *) cat "$work/rejection.log" >&2; exit 1 ;;
    esac
    printf 'Expected proof rejection in %s (%s)\n' "$declaration" "$target"
)

check_change PadHop.ec CheckPad.ec 'k <$ {0,1};' 'k <$ dunit false;' PadHop.ec pad_hop
check_change PadHop.ec CheckPad.ec 'if m then !k else k' k CheckPad.ec intended_mask
check_change AdaptiveBirthday.ec CheckBirthday.ec \
    'r <$ dinter 0 (outputs - 1);' 'r <$ dunit 0;' AdaptiveBirthday.ec birthday_bound
check_change AdaptiveBirthday.ec CheckBirthday.ec \
    'return table.[x];' 'return None;' CheckBirthday.ec returns_cached
