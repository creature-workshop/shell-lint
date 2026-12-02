#!/usr/bin/env bash

import "$SHELL_LINT_DIR/shell/lint/checks/shell/function-variable/api.sh"

:<<'DOC'
The function-variable check: one lint check plugin. See shell/lint/registry.sh
for what the roles mean.
DOC
@check.function-variable() {
  @summary() {
    println "A variable does not have the name of a function."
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
      "Name the variable for the function it belongs to, then a word that is" \
      "not itself a function: __git__provenance__why, not" \
      "__git__provenance__reason, when __git__provenance__reason is a" \
      "function. A result takes a different name from the function that" \
      "writes it. Mark a line the rule does not fit with" \
      "'# function-variable-check: allow' and say why."
  }

  @run() {
    lint__checks__shell__function_variable__run "$@"
  }
}
