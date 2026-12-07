#!/bin/sh

import "$SHELL_LINT_DIR/shell/lint/api.sh"

: <<'MODULE'
The blank-after check. A command written over several lines, by a
backslash or by a $( ) that closes on a later line, is followed by a
blank line, or by the line that closes its block. The detector is
blank_after.awk over the shell-scan scanner, so a heredoc body is never
the next statement.
MODULE

# CONST: This check's directory, absolute so the caller's cwd does not matter.
__lint__checks__shell__blank_after__DIR="$SHELL_LINT_DIR/shell/lint/checks/shell/blank-after"

# CONST: The scanner runtime the detector is loaded with; it tracks the heredocs.
__lint__checks__shell__blank_after__RUNTIME="$SHELL_SCAN_DIR/shell/scan/scan.awk"

: <<'FUN'
Prints every finding the detector reports in <files...>, as
"<file>:<lineno>: <why>", every file in one awk.
FUN
__lint__checks__shell__blank_after__scan_files() {
  awk \
    -f "$__lint__checks__shell__blank_after__RUNTIME" \
    -f "$__lint__checks__shell__blank_after__DIR/blank_after.awk" \
    "$@"
}

: <<'PUB_FUN'
  Rejects a command written over several lines when the next line is
  another statement.

  Usage: lint__checks__shell__blank_after__run <opts> <files...>

  <opts> is the run's options object; this check reads nothing from it.

  A command that has to stay keeps a `# blank-after-check: allow` on the
  following line, or within the three lines above it, saying why.

  Returns 0 when every file is clean, 1 otherwise (offenders printed to
  stderr).
PUB_FUN
lint__checks__shell__blank_after__run() {
  shift
  __lint__checks__shell__blank_after__run__hits="$(lint__call_with_existing __lint__checks__shell__blank_after__scan_files "$@")"
  @defined "$__lint__checks__shell__blank_after__run__hits" || return 0

  log "$__lint__checks__shell__blank_after__run__hits"
  return 1
}
