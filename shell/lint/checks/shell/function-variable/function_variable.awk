# Flags a variable whose name is a function defined in the files this run
# reads. Two shapes count. An assignment, `name=` or a name after a binding
# word, and a result written under the called function's own name, `name
# name`. A callback passed to another command is a function, used as one,
# and is not this shape, and neither is the call itself.
#
# Loaded with the scanner runtime and the words library:
#
#   awk -f scan.awk -f words.awk -f function_variable.awk <files...>
#
# Function names are collected from every file before any line is judged, so
# a variable and the function can sit in different files, and a use can
# precede the definition. Heredoc bodies are skipped. A line carrying
# `# function-variable-check: allow` is left alone, and so is a comment.
#
# Output: "<name>:<lineno>: <message>". Vars: -v fname=<display name>
# (default FILENAME).

# True when LINE carries the marker that exempts it.
function is_allowed(line) {
  return line ~ /function-variable-check:[ \t]*allow/
}

# The function LINE defines, or nothing when it defines none. A definition
# is `name()` or `function name` at the start of the line.
function defined_function(line, __name) {
  if (match(line, re_function_keyword)) {
    __name = substr(line, RSTART, RLENGTH)
    sub(re_function_keyword_prefix, "", __name)
    return __name
  }
  if (match(line, re_function_parens)) {
    __name = substr(line, RSTART, RLENGTH)
    sub(re_leading_blank, "", __name)
    sub(re_trailing_parens, "", __name)
    return __name
  }
  return ""
}

# Records the function LINE defines.
function record_function(line, __name) {
  __name = defined_function(line)
  if (__name != "") {
    functions[__name] = 1
  }
}

# True when the name between BEFORE and AFTER is that function's definition.
function is_definition(before, after) {
  if (after !~ /^[ \t]*\(/) {
    return 0
  }
  if (before ~ /^[ \t]*$/) {
    return 1
  }
  return (before ~ /^[ \t]*function[ \t]+$/)
}

# True when the name is the first word after a call to itself, with only
# whitespace between. A later command in the same list, after && or ||, is
# the next call and not a result.
function is_result_of_call(name, before, __tail) {
  if (before !~ /[ \t]$/) {
    return 0
  }
  __tail = before
  sub(/[ \t]+$/, "", __tail)
  return (__tail == name || __tail ~ ("(^|[ \t])" name "$"))
}

# LINE with a trailing `#` comment removed. A `#` that continues a token,
# as in `${#count}`, stays.
function without_comment(line, __text) {
  __text = line
  sub(/[ \t]#.*$/, "", __text)
  return __text
}

# True when CHAR is a backslash and no quote is open.
function is_escape_outside_quote(quote, char) {
  return (quote == "" && char == "\\")
}

# True when no quote is open and CHAR is a single or double quote.
function is_opening_quote(quote, char) {
  return (quote == "" && (char == "'" || char == "\""))
}

# True when a double quote is open and CHAR is a backslash.
function is_escape_in_double_quote(quote, char) {
  return (quote == "\"" && char == "\\")
}

# True when CHAR is the quote that is open.
function is_closing_quote(quote, char) {
  return (quote != "" && char == quote)
}

# True when a quote is open.
function is_inside_quote(quote) {
  return (quote != "")
}

# LINE with quoted text replaced by spaces, so a word inside a string is not
# a name. The unquoted characters stay where they are. A backslash escapes
# the next character, and a quote ends at its pair.
function unquoted(line, __i, __n, __c, __q, __out) {
  __n = length(line)
  __q = ""
  __out = ""
  __i = 1
  while (__i <= __n) {
    __c = substr(line, __i, 1)
    if (is_escape_outside_quote(__q, __c)) {
      __out = __out " "
      __i++
      if (__i <= __n) {
        __out = __out " "
        __i++
      }
    } else if (is_opening_quote(__q, __c)) {
      __q = __c
      __out = __out " "
      __i++
    } else if (is_escape_in_double_quote(__q, __c)) {
      __out = __out " "
      __i++
      if (__i <= __n) {
        __out = __out " "
        __i++
      }
    } else if (is_closing_quote(__q, __c)) {
      __q = ""
      __out = __out " "
      __i++
    } else if (is_inside_quote(__q)) {
      __out = __out " "
      __i++
    } else {
      __out = __out __c
      __i++
    }
  }
  return __out
}

# Reports NAME at LINE of FILE once.
function report(file, lineno, name) {
  if (reported[file, lineno, name]) {
    return
  }
  reported[file, lineno, name] = 1
  fname = file
  note(lineno, "variable " name " has the name of a function")
}

# Judges one name between BEFORE and AFTER.
function judge_name(file, lineno, name, before, after) {
  if (!(name in functions)) {
    return
  }
  if (words_foreign(before, substr(after, 1, 1))) {
    return
  }
  if (words_read(before)) {
    return
  }
  if (is_definition(before, after)) {
    return
  }
  if (words_assigned(before, after) || is_result_of_call(name, before)) {
    report(file, lineno, name)
  }
}

# Judges every name on LINE. The text before a name is the whole line up to
# it, so the command word is still visible after an earlier name was read.
function judge_line(file, lineno, line, __text, __offset, __rest, __end, __name, __before, __after, __abs) {
  if (is_comment(line) || is_allowed(line)) {
    return
  }
  __text = without_comment(unquoted(line))
  __offset = 0
  __rest = __text
  while (match(__rest, /(^|[^A-Za-z0-9_@-])[A-Za-z_@][A-Za-z0-9_@]*/)) {
    __end = RSTART + RLENGTH
    if (substr(__rest, RSTART, 1) ~ /^[A-Za-z_@]/) {
      __name = substr(__rest, RSTART, RLENGTH)
      __abs = __offset + RSTART
    } else {
      __name = substr(__rest, RSTART + 1, RLENGTH - 1)
      __abs = __offset + RSTART + 1
    }
    __before = substr(__text, 1, __abs - 1)
    __after = substr(__text, __abs + length(__name), 2)
    judge_name(file, lineno, __name, __before, __after)
    __offset = __offset + __end - 1
    __rest = substr(__rest, __end)
  }
}

# Keeps LINE and the function it defines. A heredoc body is not kept.
function remember_line(line) {
  if (in_heredoc) {
    if (closes_heredoc(line)) {
      in_heredoc = 0
    }
    return
  }
  stored++
  stored_file[stored] = FILENAME
  stored_line[stored] = FNR
  stored_text[stored] = line
  if (!is_comment(line)) {
    record_function(line)
  }
  if (opens_heredoc(line)) {
    in_heredoc = 1
  }
}

# Judges one stored line.
function judge_stored(at) {
  judge_line(stored_file[at], stored_line[at], stored_text[at])
}

# Patterns a function definition matches. A definition is `function name` or
# `name()` at the start of the line.
BEGIN {
  re_function_keyword = "^[ \t]*function[ \t]+[A-Za-z_@][A-Za-z0-9_@]*"
  re_function_keyword_prefix = "^[ \t]*function[ \t]+"
  re_function_parens = "^[ \t]*[A-Za-z_@][A-Za-z0-9_@]*[ \t]*\\(\\)"
  re_leading_blank = "^[ \t]*"
  re_trailing_parens = "[ \t]*\\(\\)$"
}

FNR == 1 {
  in_heredoc = 0
}

{
  remember_line($0)
}

END {
  for (__at = 1; __at <= stored; __at++) {
    judge_stored(__at)
  }
}
