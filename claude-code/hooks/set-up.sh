#!/bin/sh
# Puts Prymer on this Mac, or brings it up to date, and starts it. prymer.sh runs this in the background as a chat
# starts. It prints nothing: what went wrong goes in ~/Library/Application Support/app.prymer.machine/logs/set-up.log.
#
# A copy that works is only ever replaced by a whole one that passed every check, in one move. Nothing a person has
# in their shell changes where Prymer comes from or how it's checked.

PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH

latest='https://github.com/builtbyberry/prymer-plugins/releases/download/prymer-latest/latest.json'

# Signed with our own Developer ID: Apple's certificates, our team, and Prymer's own name.
signed_by_us='=anchor apple generic and identifier "app.prymer.cli" and certificate leaf[subject.OU] = "3A5B83E5D4" and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists'

[ -n "$HOME" ] && [ "$(uname)" = Darwin ] || exit 0

unset UNZIP UNZIPOPT
for name in $(env | sed -nE 's/^((PRYMER_|PERL)[A-Za-z0-9_]*)=.*/\1/p'); do
    unset "$name"
done

script="$(cd "$(dirname "$0")" && pwd)/set-up.sh"
cd / || exit 1

bin="$HOME/.local/bin"
prymer="$bin/prymer"
folder="$HOME/Library/Application Support/app.prymer.machine"
state="$folder/set-up"
log="$folder/logs/set-up.log"
starts_at_login="$HOME/Library/LaunchAgents/app.prymer.machine.plist"
work=

fail() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >>"$log"
    : >"$state/failed"
    exit 1
}

# Runs a command and stops it after this many seconds, so one that hangs can't keep the next set-up waiting.
within() {
    /usr/bin/perl -e 'alarm shift; exec @ARGV or exit 127' "$@"
}

fetch() {
    curl -q -fsSL --proto '=https' --proto-redir '=https' --connect-timeout 15 --speed-limit 1000 --speed-time 60 \
        -o "$2" "$1" 2>>"$log"
}

version_of() {
    within 30 "$1" --version 2>/dev/null | sed -n 's/^Prymer \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$/\1/p'
}

# Whether version $1 comes after version $2. No version at all comes before every other.
is_after() {
    awk -v a="$1" -v b="$2" 'BEGIN {
        split(a, x, "."); split(b, y, ".")
        for (i = 1; i <= 3; i++) if (x[i] + 0 != y[i] + 0) exit !(x[i] + 0 > y[i] + 0)
        exit b != ""
    }'
}

# Starts Prymer now and at login. One installed with a folder of its own (`machine:install --home`) keeps it.
start() {
    its_folder="$(plutil -extract ProgramArguments.3 raw -o - "$starts_at_login" 2>/dev/null)" || its_folder=
    set --
    if [ -n "$its_folder" ]; then
        set -- --home "$its_folder"
    fi
    within 180 "$prymer" machine:install "$@" >>"$log" 2>&1 && answers && rm -f "$state/start-pending"
}

# macOS takes a program that stops as soon as it starts, so Prymer has started only once it answers. It brings its
# database up to date first.
answers() {
    tries=0
    until curl -q -fs --noproxy '*' --max-time 2 http://127.0.0.1:4517/api/status 2>/dev/null | grep -q '"paired"'; do
        tries=$((tries + 1))
        [ "$tries" -lt 60 ] || return 1
        sleep 1
    done
}

set_up() {
    trap 'if [ -n "$work" ]; then rm -rf "$work"; fi' EXIT
    trap 'fail "The set-up was stopped partway."' INT TERM

    # The last set-up put Prymer here but couldn't start it. This needs no network. If it still won't start, a newer
    # one may.
    if [ -e "$state/start-pending" ] && [ -x "$prymer" ]; then
        start
    fi

    mkdir -p "$bin" || fail "Couldn't make $bin."
    # Left by a set-up that was cut off. Only one runs at a time, so nobody is using them.
    rm -rf "$bin"/.prymer-set-up.*
    work="$(mktemp -d "$bin/.prymer-set-up.XXXXXX")" || fail "Couldn't make a folder to work in."

    fetch "$latest" "$work/latest.json" || fail "Couldn't find out which Prymer is the newest."
    version="$(plutil -extract version raw -o - "$work/latest.json" 2>/dev/null)"
    url="$(plutil -extract url raw -o - "$work/latest.json" 2>/dev/null)"
    sha256="$(plutil -extract sha256 raw -o - "$work/latest.json" 2>/dev/null)"
    echo "$version" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+' || fail "The newest Prymer has no version we can read."
    echo "$sha256" | grep -Eqx '[0-9a-f]{64}' || fail "The newest Prymer has no checksum."

    had_one=no
    here=
    if [ -e "$prymer" ]; then
        had_one=yes
        here="$(version_of "$prymer")"
    fi

    if ! is_after "$version" "$here"; then
        [ ! -e "$state/start-pending" ] || fail "Prymer is on this Mac, but it didn't start."
        rm -f "$state/failed"
        return
    fi

    fetch "$url" "$work/prymer.zip" || fail "The download of Prymer $version didn't finish."
    [ "$(shasum -a 256 "$work/prymer.zip" | cut -d ' ' -f 1)" = "$sha256" ] ||
        fail "The download of Prymer $version doesn't match its checksum, so it wasn't used."
    within 120 unzip -q "$work/prymer.zip" prymer -d "$work/new" >>"$log" 2>&1 ||
        fail "The download of Prymer $version didn't open."
    new="$work/new/prymer"
    [ -f "$new" ] && [ ! -L "$new" ] || fail "The download of Prymer $version has no program in it."
    within 120 codesign --verify --strict -R "$signed_by_us" "$new" >>"$log" 2>&1 ||
        fail "The download of Prymer $version isn't signed by us, so it wasn't used."
    chmod 755 "$new"
    [ "$(version_of "$new")" = "$version" ] || fail "The download of Prymer $version doesn't run on this Mac."

    # Someone who ran `prymer machine:uninstall` gets the new copy, but it doesn't start again on its own.
    if [ "$had_one" = no ] || [ -e "$starts_at_login" ]; then
        : >"$state/start-pending"
        # Whatever went wrong before this copy came isn't wrong with it.
        rm -f "$state/failed"
    fi
    mv -f "$new" "$prymer" || fail "Couldn't put Prymer $version in $bin."
    if [ -e "$state/start-pending" ]; then
        start || fail "Prymer $version is on this Mac, but it didn't start."
    fi

    rm -f "$state/failed"
}

# Everything is read before any of it runs, since an update of the plugin can change this file meanwhile.
main() {
    if [ "$1" = locked ]; then
        set_up
        exit 0
    fi

    (umask 077 && mkdir -p "$state" "$folder/logs") || exit 1

    # The lock is on an open file this script keeps until it ends, so a set-up that's killed lets it go.
    /usr/bin/perl -e '
        use Fcntl qw(:DEFAULT :flock);
        sysopen(my $lock, shift, O_RDWR | O_CREAT, 0600) or exit 73;
        flock($lock, LOCK_EX | LOCK_NB) or exit 75;
        fcntl($lock, F_SETFD, 0) or exit 73;
        exec @ARGV or exit 73;
    ' "$state/lock" /bin/sh "$script" locked
    ended=$?
    case $ended in
        0 | 1) ;; # It's done, or it wrote down what went wrong itself.
        75) ;; # Another set-up is running.
        *) fail "The set-up stopped before it could finish ($ended)." ;;
    esac
}

main "$@"; exit
