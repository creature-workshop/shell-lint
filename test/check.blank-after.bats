#!/usr/bin/env bats

setup() {
  load helpers/setup.bash
  load helpers/lint_fixtures.bash
  source "$SHELL_LINT_DIR/shell/lint/checks/shell/blank-after/api.sh"
}

@test "blank-after: flags a continued command followed by another statement" {
  __file="$(fixture patch.sh <<'FIX'
show() {
  @patch out "$pipe" \
    '.token' "$token"
  if @is_true "$notes"; then
    :
  fi
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_failure
  assert_output --partial "patch.sh:4:"
  assert_output --partial "followed by another statement"
}

@test "blank-after: a blank line after a continued command stays" {
  __file="$(fixture gap.sh <<'FIX'
show() {
  @patch out "$pipe" \
    '.token' "$token"

  if @is_true "$notes"; then
    :
  fi
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}

@test "blank-after: a closing brace may follow a continued command" {
  __file="$(fixture brace.sh <<'FIX'
show() {
  printf '%s' \
    "$1"
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}

@test "blank-after: a command on one line may be followed by another" {
  __file="$(fixture one.sh <<'FIX'
show() {
  printf '%s' "$1"
  printf '%s' "$2"
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}

@test "blank-after: flags a substitution that closes on a later line" {
  __file="$(fixture sub.sh <<'FIX'
show() {
  value="$(
    echo "$1"
  )"
  printf '%s' "$value"
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_failure
  assert_output --partial "sub.sh:5:"
}

@test "blank-after: a substitution that closes on its own line stays" {
  __file="$(fixture same.sh <<'FIX'
show() {
  [ "$(tool "${tag#v}" "$cur")" = "1" ] || continue
  next
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}

@test "blank-after: a heredoc body is not the next statement" {
  __file="$(fixture doc.sh <<'FIX'
show() {
  cat <<'EOF'
  printf '%s' "$1"
EOF
  printf '%s' "$2"
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}

@test "blank-after: an allow within the three lines above keeps the command" {
  __file="$(fixture allow.sh <<'FIX'
show() {
  printf '%s' \
    "$1"
  # blank-after-check: allow -- the next call is the pair
  printf '%s' "$2"
}
FIX
)"

  @obj opts
  run lint__checks__shell__blank_after__run "$opts" "$__file"
  assert_success
}
