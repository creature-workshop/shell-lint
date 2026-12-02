#!/usr/bin/env bats
# Covers function_variable.awk through lint__checks__shell__function_variable__run:
# a variable does not have the name of a function.

setup() {
  load helpers/setup.bash
  load helpers/lint_fixtures.bash
  source "$SHELL_LINT_DIR/shell/lint/checks/shell/function-variable/api.sh"
}

@test "lint__checks__shell__function_variable__run: an assignment of a function's name is a finding" {
  __f="$(fixture assigned.sh <<'FIX'
__git__provenance__reason() {
  println "$1"
}

git__provenance() {
  __git__provenance__reason="$(__git__provenance__reason "$1")"
  println "$__git__provenance__reason"
}
FIX
)"

  @obj at1
  run lint__checks__shell__function_variable__run "$at1" "$__f"
  assert_failure
  assert_output --partial "$__f:6: variable __git__provenance__reason has the name of a function"
  refute_output --partial "$__f:1:"
  refute_output --partial "$__f:7:"
}

@test "lint__checks__shell__function_variable__run: a result named with the called function is a finding" {
  __f="$(fixture result.sh <<'FIX'
__github__publish_release__opens() {
  println "$1"
}

github__publish_release() {
  __github__publish_release__opens __github__publish_release__opens "$1"
}
FIX
)"

  @obj at2
  run lint__checks__shell__function_variable__run "$at2" "$__f"
  assert_failure
  assert_output --partial "$__f:6: variable __github__publish_release__opens has the name of a function"
  refute_output --partial "$__f:1:"
}

@test "lint__checks__shell__function_variable__run: a variable with its own segment is clean" {
  __f="$(fixture segment.sh <<'FIX'
__git__provenance__reason() {
  println "$1"
}

git__provenance() {
  __git__provenance__why="$(__git__provenance__reason "$1")"
  println "$__git__provenance__why"
}
FIX
)"

  @obj at3
  run lint__checks__shell__function_variable__run "$at3" "$__f"
  assert_success
  assert_output ""
}

@test "lint__checks__shell__function_variable__run: a second call after && is clean, and a hyphenated word is clean" {
  __f="$(fixture list.sh <<'FIX'
@defined() {
  println "$1"
}

since() {
  println "$1"
}

use() {
  @defined "$owner" && @defined "$repo"
  git fetch --shallow-since="$when"
}
FIX
)"

  @obj at8
  run lint__checks__shell__function_variable__run "$at8" "$__f"
  assert_success
  assert_output ""
}

@test "lint__checks__shell__function_variable__run: a word inside a string is clean" {
  __f="$(fixture quoted.sh <<'FIX'
options() {
  println "$1"
}

create_release() {
  error "Cannot create release endpoint for options: $token"
}
FIX
)"

  @obj at7
  run lint__checks__shell__function_variable__run "$at7" "$__f"
  assert_success
  assert_output ""
}

@test "lint__checks__shell__function_variable__run: a callback passed to another command is clean" {
  __f="$(fixture callback.sh <<'FIX'
__git__provenance__offends() {
  println "$1"
}

git__provenance() {
  @find __git__provenance__offends "$1"
}
FIX
)"

  @obj at4
  run lint__checks__shell__function_variable__run "$at4" "$__f"
  assert_success
  assert_output ""
}

@test "lint__checks__shell__function_variable__run: a heredoc, a comment and an allowed line are clean" {
  __f="$(fixture held.sh <<'FIX'
__git__provenance__reason() {
  println "$1"
}

git__provenance() {
  cat <<'SAMPLE'
__git__provenance__reason="$(__git__provenance__reason x)"
SAMPLE
  # __git__provenance__reason="$(__git__provenance__reason x)"
  __git__provenance__reason="$(__git__provenance__reason x)" # function-variable-check: allow the name the caller asked for
}
FIX
)"

  @obj at5
  run lint__checks__shell__function_variable__run "$at5" "$__f"
  assert_success
  assert_output ""
}

@test "lint__checks__shell__function_variable__run: a function in another file makes the assignment a finding" {
  __fn="$(fixture other/fn.sh <<'FIX'
__labels__establish__missing() {
  println "$1"
}
FIX
)"
  __use="$(fixture other/use.sh <<'FIX'
labels__establish() {
  __labels__establish__missing="$(__labels__establish__missing "$1")"
}
FIX
)"

  @obj at6
  run lint__checks__shell__function_variable__run "$at6" "$__use" "$__fn"
  assert_failure
  assert_output --partial "$__use:2: variable __labels__establish__missing has the name of a function"
  refute_output --partial "$__fn:"
}
