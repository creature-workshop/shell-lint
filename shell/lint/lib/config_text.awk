# Shared scan for the checks that keep a test off the text of a repository
# file. Loaded between the scanner and one detector:
#   awk -f scan.awk -f config_text.awk -f <detector>.awk
#
# The detector defines three functions. config_text_matches(text) is true
# when TEXT names that check's files. config_text_allow_name() is the allow
# comment's name, such as ci-as-text-check. config_text_finding() is the
# line note() prints.
#
# grep, sed, awk, head, tail, cut, jq and yq count, including after bats'
# run. A path under fixtures, or in a temporary project the test built,
# does not: that file is a fixture the test hands to a program. A variable
# assigned to a repository path counts where the command uses it. The
# detector's allow comment on the line, or within the three lines above
# it, keeps the read. A heredoc body is skipped.

# Reads one line of the file.
function main(line, __code) {
  if (FNR == 1) {
    begin_file()
  }
  if (in_heredoc) {
    if (closes_heredoc(line)) {
      in_heredoc = 0
    }
    return
  }
  if (line_allows(line)) {
    allow_until = FNR + 3
  }
  __code = without_comment(line)
  remember_assignment(__code)
  if (command_reads_config(__code) && FNR > allow_until) {
    note(FNR, config_text_finding())
  }
  if (opens_heredoc(line)) {
    in_heredoc = 1
  }
}

# Clears the state a fresh file starts in.
function begin_file() {
  in_heredoc = 0
  allow_until = 0
  delete config_var
}

# True when LINE carries this detector's allow comment.
function line_allows(line, __pat) {
  __pat = config_text_allow_name() ":[ \t]*allow"
  return (line ~ __pat)
}

# The line up to its comment: a # at the start of the line or after a blank.
function without_comment(line) {
  sub(/(^|[ \t])#.*$/, "", line)
  return line
}

# Remembers NAME when this line assigns it a repository path this detector
# matches, and forgets it when the line assigns it anything else.
function remember_assignment(line, __name, __value, __start) {
  if (!match(line, /^[ \t]*[A-Za-z_][A-Za-z0-9_]*=/)) {
    return
  }
  __start = RSTART + RLENGTH
  __name = substr(line, RSTART, RLENGTH)
  gsub(/^[ \t]*/, "", __name)
  sub(/=$/, "", __name)
  __value = substr(line, __start)
  if (is_repo_config(__value)) {
    config_var[__name] = 1
  } else {
    delete config_var[__name]
  }
}

# True when LINE runs a text reader in command position, bats' run included,
# and one argument is a repository path this detector matches, or a variable
# holding one.
function command_reads_config(line, __n, __i, __tok) {
  if (!is_reader_command(line)) {
    return 0
  }
  __n = split(line, __tok, /[ \t]+/)
  for (__i = 1; __i <= __n; __i++) {
    if (token_is_config(__tok[__i])) {
      return 1
    }
  }
  return 0
}

# True when a text reader is the command, or the command after bats' run.
function is_reader_command(line) {
  return (line ~ /(^|[;&|(]|run)[ \t]*(grep|sed|awk|head|tail|cut|jq|yq)([ \t]|$)/)
}

# True when TOKEN is a repository path this detector matches, or names a
# variable this file assigned to one.
function token_is_config(token, __bare, __name) {
  __bare = token
  gsub(/^["']|["']$/, "", __bare)
  if (is_repo_config(__bare)) {
    return 1
  }
  if (!match(__bare, /\$\{?[A-Za-z_][A-Za-z0-9_]*/)) {
    return 0
  }
  __name = substr(__bare, RSTART + 1, RLENGTH - 1)
  sub(/^\{/, "", __name)
  return (config_var[__name] == 1)
}

# True when TEXT names a file this detector matches. A fixture path and a
# file in a temporary project do not.
function is_repo_config(text) {
  if (text ~ /fixtures\/|TEST_PROJ|BATS_|TMPROOT|TMPDIR/) {
    return 0
  }
  return config_text_matches(text)
}

{ main($0) }
