# The terraform-as-text detector. Loaded after config_text.awk:
#   awk -f scan.awk -f config_text.awk -f terraform_as_text.awk
#
# A Terraform file is a path whose extension is .tf.

# True when TEXT names a Terraform file.
function config_text_matches(text) {
  if (text ~ /\.tf([^A-Za-z0-9_]|$)/) {
    return 1
  }
  return 0
}

# The allow comment this check reads.
function config_text_allow_name() {
  return "terraform-as-text-check"
}

# The finding note() prints.
function config_text_finding() {
  return "a test reads a Terraform file as text; test the program, not the file"
}
