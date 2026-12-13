#!/bin/sh

import "$SHELL_LINT_DIR/shell/lint/api.sh"

: <<'MODULE'
The terraform-as-text check. A test runs the program that reads a
Terraform file and checks what the program returns. A fixture the test
builds is that program's input, and this check leaves it alone. The
detector is terraform_as_text.awk over the shared config-text scan, so a
heredoc body is never a test.
MODULE

# CONST: This check's directory, absolute so the caller's cwd does not matter.
__lint__checks__shell__terraform_as_text__DIR="$SHELL_LINT_DIR/shell/lint/checks/shell/terraform-as-text"

# CONST: The scanner runtime the detector is loaded with; it tracks the heredocs.
__lint__checks__shell__terraform_as_text__RUNTIME="$SHELL_SCAN_DIR/shell/scan/scan.awk"

# CONST: The scan the three config-text checks share.
__lint__checks__shell__terraform_as_text__SHARED="$SHELL_LINT_DIR/shell/lint/lib/config_text.awk"

: <<'FUN'
Prints every finding the detector reports in <files...>, as
"<file>:<lineno>: <why>", every file in one awk.
FUN
__lint__checks__shell__terraform_as_text__scan_files() {
  awk \
    -f "$__lint__checks__shell__terraform_as_text__RUNTIME" \
    -f "$__lint__checks__shell__terraform_as_text__SHARED" \
    -f "$__lint__checks__shell__terraform_as_text__DIR/terraform_as_text.awk" \
    "$@"
}

: <<'PUB_FUN'
  Rejects a test that reads a Terraform file as text.

  Usage: lint__checks__shell__terraform_as_text__run <opts> <files...>

  <opts> is the run's options object; this check reads nothing from it.

  A read the rule does not fit keeps a `# terraform-as-text-check: allow`
  on the line, or within the three lines above it, saying why.

  Returns 0 when every file is clean, 1 otherwise (offenders printed to
  stderr).
PUB_FUN
lint__checks__shell__terraform_as_text__run() {
  shift
  __lint__checks__shell__terraform_as_text__run__hits="$(lint__call_with_existing __lint__checks__shell__terraform_as_text__scan_files "$@")"
  @defined "$__lint__checks__shell__terraform_as_text__run__hits" || return 0

  log "$__lint__checks__shell__terraform_as_text__run__hits"
  return 1
}
