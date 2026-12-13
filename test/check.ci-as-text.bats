#!/usr/bin/env bats

setup() {
  load helpers/setup.bash
  load helpers/lint_fixtures.bash
  source "$SHELL_LINT_DIR/shell/lint/checks/shell/ci-as-text/api.sh"
}

@test "ci-as-text: flags a text read of a CI file and ignores terraform and a manifest" {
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
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:2:"
  assert_output --partial "a test reads a CI definition as text"
  refute_output --partial "$__file:7:"
  refute_output --partial "$__file:11:"
}

@test "ci-as-text: flags a workflow and a forgejo workflow" {
  __file="$(fixture workflows.sh <<'FIX'
@test "the workflow runs" {
  run yq '.jobs' .github/workflows/ci.yml
  run grep timeout .forgejo/workflows/ci.yml
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:2:"
  assert_output --partial "$__file:3:"
}

@test "ci-as-text: flags a reader of a variable that holds a CI path" {
  __file="$(fixture variable.sh <<'FIX'
setup() {
  RULES="$SHELLOPS_DIR/.gitlab-ci/presets/rules.yml"
}

@test "the mark is in the preset" {
  run sed -n '/^\\.rules--check:/,/^\\.rules--/p' "$RULES"
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:6:"
  refute_output --partial "$__file:2:"
}

@test "ci-as-text: passes a program given a fixture, a write, and a path under fixtures" {
  __file="$(fixture program.sh <<'FIX'
@test "the reader returns the org" {
  echo '{}' > "$TEST_PROJ/manifest.json"
  run manifest_reader "$TEST_PROJ/manifest.json"
  assert_output "org"
}

@test "the fixture file is the program's input" {
  run my_program test/fixtures/ci/pipeline.yml
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_success
}

@test "ci-as-text: passes a CI path named in a comment, a heredoc or a string" {
  __file="$(fixture named.sh <<'FIX'
: <<'FUN'
The preset lives at .gitlab-ci/presets/rules.yml.
  run grep mark .gitlab-ci/presets/rules.yml
FUN
show() {
  # .gitlab-ci/presets/rules.yml is the file the job includes
  println "read .gitlab-ci/presets/rules.yml"
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_success
}

@test "ci-as-text: passes a read marked allow on the line or within the three lines above" {
  __file="$(fixture allowed.sh <<'FIX'
@test "kept" {
  # ci-as-text-check: allow -- the pipeline cannot show a job that never starts
  run grep -c '^hidden:' .gitlab-ci/presets/shellops.yml
  run head -n 1 .gitlab-ci/presets/shellops.yml # ci-as-text-check: allow -- same reason
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_success
}

@test "ci-as-text: another check's allow does not cover a CI read" {
  __file="$(fixture wrong.sh <<'FIX'
@test "kept" {
  # terraform-as-text-check: allow -- wrong check
  run grep -c '^hidden:' .gitlab-ci/presets/shellops.yml
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:3:"
}

@test "ci-as-text: flags a read more than three lines below an allow" {
  __file="$(fixture late.sh <<'FIX'
@test "kept" {
  # ci-as-text-check: allow -- only the next read
  run grep -c '^hidden:' .gitlab-ci/presets/shellops.yml
  one
  two
  three
  run grep -c '^other:' .gitlab-ci/presets/shellops.yml
}
FIX
)"

  @obj opts
  run lint__checks__shell__ci_as_text__run "$opts" "$__file"
  assert_failure
  assert_output --partial "$__file:7:"
  refute_output --partial "$__file:3:"
}
