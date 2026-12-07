#!/usr/bin/env bash

import "$SHELL_LINT_DIR/shell/lint/checks/shell/blank-after/api.sh"

:<<'DOC'
The blank-after check: one lint check plugin. See shell/lint/registry.sh
for what the roles mean.
DOC
@check.blank-after() {
  @summary() {
    println "A command written over several lines is followed by a blank line."
  }

  @languages() {
    @arr __at_out shell
    println "$__at_out"
  }

  @scopes() {
    @arr __at_out code
    println "$__at_out"
  }

  @hint() {
    printf '%s\n' \
      "Leave a blank line after a command written over several lines." \
      "A closing brace, fi, done, esac, ;; or ) may follow it directly." \
      "A command that has to stay keeps '# blank-after-check: allow' on" \
      "the following line, or within the three lines above it, saying why."
  }

  @run() {
    lint__checks__shell__blank_after__run "$@"
  }
}
