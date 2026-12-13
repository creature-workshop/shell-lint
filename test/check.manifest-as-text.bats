#!/usr/bin/env bats

setup() {
  load helpers/setup.bash
  load helpers/lint_fixtures.bash
  source "$SHELL_LINT_DIR/shell/lint/checks/shell/manifest-as-text/api.sh"
}

@test "manifest-as-text: flags a text read of a manifest and ignores CI and terraform" {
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
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:11:"
  assert_output --partial "a test reads a repository manifest as text"
  refute_output --partial "$__file:2:"
  refute_output --partial "$__file:7:"
}

@test "manifest-as-text: flags a reader of a variable that holds a manifest path" {
  __file="$(fixture variable.sh <<'FIX'
setup() {
  MANIFEST="$SHELLOPS_DIR/manifest.json"
}

@test "the manifest names the org" {
  run yq '.org' "$MANIFEST"
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:6:"
  refute_output --partial "$__file:2:"
}

@test "manifest-as-text: passes a program given a fixture and a path under fixtures" {
  __file="$(fixture program.sh <<'FIX'
@test "the reader returns the org" {
  echo '{}' > "$TEST_PROJ/manifest.json"
  run manifest_reader "$TEST_PROJ/manifest.json"
  run my_program test/fixtures/manifest.json
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_success
}

@test "manifest-as-text: passes a manifest named in a comment, a heredoc or a string" {
  __file="$(fixture named.sh <<'FIX'
: <<'FUN'
The manifest lives at manifest.json.
  run yq '.org' manifest.json
FUN
show() {
  # manifest.json names the org
  println "read manifest.json"
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_success
}

@test "manifest-as-text: passes a read marked allow on the line or within the three lines above" {
  __file="$(fixture allowed.sh <<'FIX'
@test "kept" {
  # manifest-as-text-check: allow -- the reader is the program under test
  run yq '.org' manifest.json
  run jq '.org' manifest.yaml # manifest-as-text-check: allow -- same reason
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_success
}

@test "manifest-as-text: another check's allow does not cover a manifest read" {
  __file="$(fixture wrong.sh <<'FIX'
@test "kept" {
  # ci-as-text-check: allow -- wrong check
  run yq '.org' manifest.json
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:3:"
}

@test "manifest-as-text: flags a read more than three lines below an allow" {
  __file="$(fixture late.sh <<'FIX'
@test "kept" {
  # manifest-as-text-check: allow -- only the next read
  run yq '.org' manifest.json
  one
  two
  three
  run jq '.name' manifest.json
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:7:"
  refute_output --partial "$__file:3:"
}

@test "manifest-as-text: a manifest path held in a variable is not a manifest by spelling" {
  __file="$(fixture spelling.sh <<'FIX'
@test "the org" {
  run yq '.org' "$OTHER/manifest.json"
}
FIX
)"

  @obj opts
  run lint__checks__shell__manifest_as_text__run "$opts" "$__file"
  assert_success
}
