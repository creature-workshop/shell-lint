#!/usr/bin/env bats

setup() {
  load helpers/setup.bash
  load helpers/lint_fixtures.bash
  source "$SHELL_LINT_DIR/shell/lint/checks/shell/terraform-as-text/api.sh"
}

@test "terraform-as-text: flags a text read of a terraform file and ignores CI and a manifest" {
  __file="$(fixture reads.sh <<'FIX'
@test "the docs preview job runs on a merge request" {
  run grep -A3 '^docs-preview:' .gitlab-ci/docs.yml
  assert_output --partial 'merge_request_event'
}

@test "the schedule exists" {
  run sed -n '1,20p' .ops/infra/schedules.tf
}

@test "the manifest names the org" {
  run yq '.org' "$SHELLOPS_DIR/manifest.json"
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:7:"
  assert_output --partial "a test reads a Terraform file as text"
  refute_output --partial "$__file:2:"
  refute_output --partial "$__file:11:"
}

@test "terraform-as-text: flags a reader of a variable that holds a terraform path" {
  __file="$(fixture variable.sh <<'FIX'
setup() {
  SCHEDULES="$SHELLOPS_DIR/.ops/infra/schedules.tf"
}

@test "the schedule exists" {
  run sed -n '1,20p' "$SCHEDULES"
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:6:"
  refute_output --partial "$__file:2:"
}

@test "terraform-as-text: passes a program given a fixture and a path under fixtures" {
  __file="$(fixture program.sh <<'FIX'
@test "the fixture file is the program's input" {
  echo '' > "$TEST_PROJ/schedules.tf"
  run terraform_reader "$TEST_PROJ/schedules.tf"
  run my_program test/fixtures/infra/schedules.tf
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_success
}

@test "terraform-as-text: passes a terraform path named in a comment, a heredoc or a string" {
  __file="$(fixture named.sh <<'FIX'
: <<'FUN'
The schedule lives at .ops/infra/schedules.tf.
  run sed -n '1,20p' .ops/infra/schedules.tf
FUN
show() {
  # .ops/infra/schedules.tf is the schedule
  println "read .ops/infra/schedules.tf"
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_success
}

@test "terraform-as-text: passes a read marked allow on the line or within the three lines above" {
  __file="$(fixture allowed.sh <<'FIX'
@test "kept" {
  # terraform-as-text-check: allow -- the plan output is the contract
  run head -n 1 .ops/infra/schedules.tf
  run tail -n 1 .ops/infra/schedules.tf # terraform-as-text-check: allow -- same reason
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_success
}

@test "terraform-as-text: another check's allow does not cover a terraform read" {
  __file="$(fixture wrong.sh <<'FIX'
@test "kept" {
  # ci-as-text-check: allow -- wrong check
  run head -n 1 .ops/infra/schedules.tf
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:3:"
}

@test "terraform-as-text: flags a read more than three lines below an allow" {
  __file="$(fixture late.sh <<'FIX'
@test "kept" {
  # terraform-as-text-check: allow -- only the next read
  run head -n 1 .ops/infra/schedules.tf
  one
  two
  three
  run tail -n 1 .ops/infra/schedules.tf
}
FIX
)"

  @obj opts
  run lint__checks__shell__terraform_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:7:"
  refute_output --partial "$__file:3:"
}
