# The manifest-as-text detector. Loaded after config_text.awk:
#   awk -f scan.awk -f config_text.awk -f manifest_as_text.awk
#
# A repository manifest is manifest.json or manifest.yaml, including one
# reached through SHELLOPS_DIR. A path held in another variable is not a
# manifest until an assignment in the same file says it is.

# True when TEXT names a repository manifest.
function config_text_matches(text) {
  if (text ~ /SHELLOPS_DIR\/(.*\/)?manifest\.(json|ya?ml)/) {
    return 1
  }
  if (text ~ /(^|[^$A-Za-z0-9_])manifest\.(json|ya?ml)([^A-Za-z0-9_]|$)/ && text !~ /\$/) {
    return 1
  }
  return 0
}

# The allow comment this check reads.
function config_text_allow_name() {
  return "manifest-as-text-check"
}

# The finding note() prints.
function config_text_finding() {
  return "a test reads a repository manifest as text; test the program, not the file"
}
