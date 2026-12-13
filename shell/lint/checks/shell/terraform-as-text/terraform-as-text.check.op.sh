#!/usr/bin/env bash

import "$SHELL_LINT_DIR/shell/lint/checks/shell/terraform-as-text/api.sh"

:<<'DOC'
The terraform-as-text check: one lint check plugin. See
shell/lint/registry.sh for what the roles mean.
DOC
@check.terraform-as-text() {
  @summary() {
    println "A test does not read a Terraform file as text."
  }

  @languages() {
    @arr __at_out shell
    println "$__at_out"
  }

  @scopes() {
    @arr __at_out tests
    println "$__at_out"
  }

  @hint() {
    printf '%s\n' \
      "Run the program that reads the Terraform file and check what it returns." \
      "A fixture the test writes is the program's input, not the repository's file." \
      "A read the rule does not fit keeps '# terraform-as-text-check: allow' on" \
      "the line, or within the three lines above it, saying why."
  }

  @run() {
    lint__checks__shell__terraform_as_text__run "$@"
  }
}
