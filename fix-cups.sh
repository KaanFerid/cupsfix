#!/usr/bin/env bash
# cupsfix - restore the packaged default cupsd.conf on affected ETAP boards.
#
# Background: some boards have a cupsd.conf with JobPrivateAccess,
# JobPrivateValues, SubscriptionPrivateAccess and SubscriptionPrivateValues
# outside their <Policy> blocks. CUPS 2.4.2-3+deb12u9 only warned about this;
# 2.4.2-3+deb12u11 fails config validation.
#
# Usage: sudo ./fix-cups.sh [--check] [--force] [--help]
#   --check  only report whether the config is affected, change nothing
#   --force  restore the default even if the config looks valid
#
# Everything lives in main() so a truncated download (curl | sudo bash)
# cannot run a partial script.

set -euo pipefail

CONF="/etc/cups/cupsd.conf"
DEFAULT="/usr/share/cups/cupsd.conf.default"

die() { echo "ERROR: $*" >&2; exit 1; }
info() { echo "==> $*"; }

usage() {
  sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'
}

main() {
  local force=0 check_only=0
  for arg in "$@"; do
    case "$arg" in
      --force)      force=1 ;;
      --check)      check_only=1 ;;
      -h|--help)    usage; exit 0 ;;
      *)            die "unknown option: $arg" ;;
    esac
  done

  [ "$(id -u)" -eq 0 ] || die "run as root (use sudo)"
  command -v cupsd >/dev/null 2>&1 || die "cupsd not found; is CUPS installed?"
  [ -f "$CONF" ]    || die "$CONF not found"
  [ -r "$DEFAULT" ] || die "$DEFAULT not found; cannot restore default"

  # Detect the problem. u11 fails validation; u9 passes but prints warnings.
  local out rc=0
  out="$(cupsd -t -c "$CONF" 2>&1)" || rc=$?

  local affected=0
  if [ "$rc" -ne 0 ] || grep -qi 'unknown directive' <<<"$out"; then
    affected=1
  fi

  if [ "$affected" -eq 0 ] && [ "$force" -eq 0 ]; then
    info "cupsd.conf is valid, nothing to do (use --force to restore the default anyway)"
    exit 0
  fi

  if [ "$affected" -eq 1 ]; then
    info "cupsd.conf problem detected:"
    echo "$out" | sed 's/^/    /'
  fi

  if [ "$check_only" -eq 1 ]; then
    [ "$affected" -eq 1 ] && { info "affected (no changes made)"; exit 2; }
    info "not affected"
    exit 0
  fi

  # Timestamped backup so re-running never overwrites an earlier backup.
  local backup
  backup="${CONF}.bak.$(date +%Y%m%d-%H%M%S)"
  cp -a "$CONF" "$backup"
  info "backup saved: $backup"

  # cat (not cp) keeps the existing file's owner and permissions.
  cat "$DEFAULT" > "$CONF"
  info "restored default from $DEFAULT"

  # Validate the new file; roll back if it somehow fails.
  if ! cupsd -t -c "$CONF" >/dev/null 2>&1; then
    cat "$backup" > "$CONF"
    die "default config failed validation; original restored from $backup"
  fi

  systemctl restart cups
  if systemctl is-active --quiet cups; then
    info "CUPS restarted and running"
  else
    echo "CUPS did not start. Check: journalctl -u cups -e" >&2
    exit 1
  fi

  info "done. Re-apply any custom printer/access settings if needed (backup: $backup)"
}

main "$@"
