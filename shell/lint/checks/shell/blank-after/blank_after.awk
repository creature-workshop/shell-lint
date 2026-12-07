# Flags a command written over several lines when the next line is another
# statement. Loaded with the scanner runtime:
# `awk -f scan.awk -f blank_after.awk`.
#
# A command runs over several lines when a line ends in a backslash, or when
# a $( ) it opens closes on a later line. The line after that command must
# be empty, or must close the block: }, fi, done, esac, ;; or ). A
# `# blank-after-check: allow` on the following line, or within the three
# lines above it, keeps the command. A heredoc body is skipped.

# Reads one line of the file.
function main(line) {
  if (FNR == 1) {
    begin_file()
  }
  if (in_heredoc) {
    read_heredoc(line)
    return
  }
  note_allow(line)
  if (blank_after_awaiting) {
    judge_gap(line)
  }
  if (is_comment(line) || is_empty(line)) {
    return
  }
  read_code(line)
}

# Clears the state a fresh file starts in.
function begin_file() {
  in_heredoc = 0
  allow_until = 0
  blank_after_depth = 0
  blank_after_slash = 0
  blank_after_awaiting = 0
  blank_after_after_doc = 0
  blank_after_single = 0
}

# True when LINE carries this check's allow marker.
function is_allow(line) {
  return (line ~ /blank-after-check:[ \t]*allow/)
}

# Remembers an allow marker for the three lines that follow it.
function note_allow(line) {
  if (is_allow(line)) {
    allow_until = FNR + 3
  }
}

# True when LINE is empty.
function is_empty(line) {
  return (line ~ /^[ \t]*$/)
}

# True when LINE closes the block the command sits in.
function is_closer(line, __body) {
  __body = line
  sub(/[ \t]*#.*/, "", __body)
  return (__body ~ /^[ \t]*(}|fi|done|esac|;;|\))[ \t]*$/)
}

# True when LINE is empty or closes the block the command sits in.
function is_gap(line) {
  if (is_empty(line)) {
    return 1
  }
  if (is_closer(line)) {
    return 1
  }
  return 0
}

# Reports the line after a continued command when it is another statement.
function judge_gap(line) {
  if (!is_gap(line) && FNR > allow_until) {
    note(FNR, "a command written over several lines is followed by another statement")
  }
  blank_after_awaiting = 0
}

# The closer of a heredoc that a continued command opened arms the next line.
function finish_heredoc() {
  in_heredoc = 0
  if (blank_after_after_doc) {
    blank_after_awaiting = 1
    blank_after_after_doc = 0
  }
}

# Reads one line of a heredoc body. The closer ends it.
function read_heredoc(line) {
  if (closes_heredoc(line)) {
    finish_heredoc()
  }
}

# True when a substitution or a backslash is still open from earlier lines.
function command_was_open() {
  return (blank_after_depth > 0 || blank_after_slash)
}

# Arms the line after a command that just closed, or the line after the
# heredoc that command opened.
function arm_after_command(opens) {
  if (opens) {
    blank_after_after_doc = 1
    return
  }
  blank_after_awaiting = 1
}

# Arms the gap check when the continued command closed on this line.
function note_command_closed(was_open, opens) {
  if (!was_open || blank_after_depth > 0 || blank_after_slash) {
    return
  }
  arm_after_command(opens)
}

# Reads one line of code: walks it, and arms the gap when a command closes.
function read_code(line, __was_open, __opens) {
  __was_open = command_was_open()
  blank_after_slash = scan_line(line)
  __opens = opens_heredoc(line)
  note_command_closed(__was_open, __opens)
  if (__opens) {
    in_heredoc = 1
  }
}

# Steps past one character of a single-quoted string. A quote ends it.
function read_quoted(i, c) {
  if (c == "'") {
    blank_after_single = 0
  }
  return i + 1
}

# True when a backslash at I is the last character, so the line continues.
function backslash_continues(i, n) {
  return (i == n)
}

# Steps past a backslash and the character it escapes.
function skip_escaped(i) {
  return i + 2
}

# True when the # at I starts a comment, not a pattern like ${tag#pat}.
function is_comment_start(line, i, c) {
  if (c != "#") {
    return 0
  }
  if (i == 1) {
    return 1
  }
  return (substr(line, i - 1, 1) ~ /[ \t;]/)
}

# True when C opens a single-quoted string.
function opens_single(c) {
  return (c == "'")
}

# True when I opens $((, which is arithmetic and not a substitution.
function is_arithmetic(line, i) {
  return (substr(line, i, 3) == "$((")
}

# Steps past a $(( .
function skip_arithmetic(i) {
  return i + 3
}

# True when I opens a $( substitution.
function is_substitution(line, i) {
  return (substr(line, i, 2) == "$(")
}

# Raises the substitution depth and steps past the $( .
function open_substitution(i) {
  blank_after_depth++
  return i + 2
}

# True when C closes a substitution this command opened.
function closes_substitution(c) {
  return (c == ")" && blank_after_depth > 0)
}

# Lowers the substitution depth and steps past the ) .
function close_substitution(i) {
  blank_after_depth--
  return i + 1
}

# Walks LINE outside of comments and single quotes. A $( that is not $((
# raises the carried depth, and a ) lowers it. Double quotes are not a
# barrier: a substitution is written inside them. Returns 1 when the line
# continues with a backslash.
function scan_line(line, __i, __n, __c) {
  blank_after_single = 0
  __i = 1
  __n = length(line)
  while (__i <= __n) {
    __c = substr(line, __i, 1)
    if (blank_after_single) {
      __i = read_quoted(__i, __c)
    } else if (__c == "\\") {
      if (backslash_continues(__i, __n)) {
        return 1
      }
      __i = skip_escaped(__i)
    } else if (is_comment_start(line, __i, __c)) {
      return 0
    } else if (opens_single(__c)) {
      blank_after_single = 1
      __i++
    } else if (is_arithmetic(line, __i)) {
      __i = skip_arithmetic(__i)
    } else if (is_substitution(line, __i)) {
      __i = open_substitution(__i)
    } else if (closes_substitution(__c)) {
      __i = close_substitution(__i)
    } else {
      __i++
    }
  }
  return 0
}

{
  main($0)
}
