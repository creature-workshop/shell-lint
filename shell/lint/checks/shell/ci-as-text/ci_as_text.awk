# The ci-as-text detector. Loaded after config_text.awk:
#   awk -f scan.awk -f config_text.awk -f ci_as_text.awk
#
# A CI definition is a .gitlab-ci file, a workflow under .github/workflows,
# or a file under .forgejo/.

# True when TEXT names a CI definition.
function config_text_matches(text) {
  if (text ~ /\.gitlab-ci/) {
    return 1
  }
  if (text ~ /\.github\/workflows/) {
    return 1
  }
  if (text ~ /\.forgejo\//) {
    return 1
  }
  return 0
}

# The allow comment this check reads.
function config_text_allow_name() {
  return "ci-as-text-check"
}

# The finding note() prints.
function config_text_finding() {
  return "a test reads a CI definition as text; test the program, not the file"
}
