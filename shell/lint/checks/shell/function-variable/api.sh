#!/bin/sh

import "$SHELL_LINT_DIR/shell/lint/api.sh"

# CONST: This check's directory, absolute so the caller's cwd does not matter.
__lint__checks__shell__function_variable__DIR="$SHELL_LINT_DIR/shell/lint/checks/shell/function-variable"

# CONST: The scanner runtime the detector is loaded with; it tracks the heredocs.
__lint__checks__shell__function_variable__RUNTIME="$SHELL_SCAN_DIR/shell/scan/scan.awk"

: <<'MODULE'
The function-variable check: a variable does not have the name of a function
defined in the files the run reads. The shell keeps the two in separate
tables, and a reader cannot.
MODULE

: <<'PUB_FUN'
Prints each variable in <files...> whose name is a function defined in those
files. An assignment and a result written under the called function's own
name are both reported. A callback passed to another command is not, and
neither is the call itself.

Usage: lint__checks__shell__function_variable__run <opts> <files...>

<opts> is the run's options object; this check reads nothing from it.
PUB_FUN
lint__checks__shell__function_variable__run() {
  shift
  __lint__checks__shell__function_variable__run__hits="$(lint__call_with_existing __lint__checks__shell__function_variable__scan "$@")"
  @defined "$__lint__checks__shell__function_variable__run__hits" || return 0

  log "$__lint__checks__shell__function_variable__run__hits"
  return 1
}

: <<'FUN'
Scans <files...> for a variable that has a function's name.
FUN
__lint__checks__shell__function_variable__scan() {
  awk \
    -f "$__lint__checks__shell__function_variable__RUNTIME" \
    -f "$SHELL_LINT_DIR/shell/lint/lib/words.awk" \
    -f "$__lint__checks__shell__function_variable__DIR/function_variable.awk" \
    "$@"
}
