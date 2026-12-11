#!/bin/sh
set -eu
# Prints an annotation with each argument on a line of its own, and fails. The text escapes %, CR, and LF, as GitHub
# reads the text of a workflow command, so no line of it is a command.
fail() {
    printf '::error::%s\n' "$(printf '%s\n' "$@" | awk '{ gsub(/%/, "%25"); gsub(/\r/, "%0D"); printf "%s%s", (NR > 1 ? "%0A" : ""), $0 }')"
    exit 1
}
case ${1:-} in
install)
    here=$(dirname "$0")
    release=0.1.0
    VERSION=${VERSION:-$release}
    REVISION=
    if [ "$VERSION" = "$release" ]; then
        REVISION=c2aeb142d5381054eb7516235b3125552165c550
    fi
    log=$RUNNER_TEMP/subrosa-install.log
    if [ "$RUNNER_OS" = Windows ]; then
        bin=$RUNNER_TEMP\\subrosa-bin
        installer() { powershell -NoProfile -NonInteractive -File "$here/install.ps1" "$VERSION" "$REVISION"; }
    else
        bin=$RUNNER_TEMP/subrosa-bin
        installer() { sh "$here/install.sh" "$VERSION" "$REVISION"; }
    fi
    export SUBROSA_INSTALL="$bin"
    installer > "$log" 2>&1 || fail 'the installer of sr failed:' "$(cat "$log")"
    # Each installer prints the verified digest and the name of the archive, as sha256sum prints them.
    verified=$(tr -d '\r' < "$log" | grep -E '^[0-9a-f]{64}  subrosa-') || fail 'the installer printed no verified digest:' "$(cat "$log")"
    printf '%s\n' "$bin" >> "$GITHUB_PATH"
    printf 'SUBROSA_STORE=%s\n' "$RUNNER_TEMP/subrosa-store" >> "$GITHUB_ENV"
    printf 'run=%s\n' "$(printf '%s' "$RUN" | cksum | cut -d ' ' -f 1)" >> "$GITHUB_OUTPUT"
    # The 0.1.0 CLI shares libraries only on macOS. Keep the ordinary cache on its other hosts.
    if [ -n "${TEAM_REMOTE:-}" ] && { [ "$RUNNER_OS" = macOS ] || [ "$VERSION" != 0.1.0 ]; }; then
        printf 'team=true\n' >> "$GITHUB_OUTPUT"
    fi
    printf 'Installed sr %s from %s, SHA-256 %s\n' "$VERSION" "${verified#*  }" "${verified%%  *}"
    ;;
run)
    if [ -n "${TEAM_REMOTE:-}" ]; then
        export SUBROSA_REMOTE="$TEAM_REMOTE" SUBROSA_REMOTE_STAGE="$RUNNER_TEMP/subrosa-team"
        export SUBROSA_REMOTE_REQUIRED="${SUBROSA_REMOTE_REQUIRED:-true}"
        if [ "$RUN" != 'store publish' ] && [ "${GITHUB_REF_PROTECTED:-}" = true ] && [ "${GITHUB_EVENT_NAME:-}" = push ]; then
            mkdir -p "$SUBROSA_REMOTE_STAGE"
            # The handoff can contain zero eligible libraries.
            : > "$SUBROSA_REMOTE_STAGE/handoff"
        fi
    fi
    set -f
    # shellcheck disable=SC2086 # Each word of RUN is one argument.
    exec sr $RUN
    ;;
*) fail 'usage: action.sh install|run' ;;
esac
