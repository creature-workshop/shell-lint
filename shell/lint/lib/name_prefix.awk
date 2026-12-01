# The module path a library file's names begin with. Loaded ahead of a check
# that judges names:
#
#   awk -v root=<repository root> -f scan.awk -f name_prefix.awk -f <check>.awk
#
# The path is the directories under a library root joined by __; a file
# sitting in the root itself takes its path from its own name, and
# interpreter/ is one module. library_root.awk names the roots and keys a
# path, and is loaded ahead of this file.
# A directory with no barrel of its own is not a module: its files belong
# to the nearest directory above it that has one, and take that directory's
# path. A file with no barrel anywhere above it keeps its own directory's
# path.
# A private name begins with __ and then that path; a public name begins
# with the path alone. The import barrel's stem is one constant here, and a
# function's variables take the path and then the function's own name.

# The stem of a module's import barrel, the file that is the module and so
# never a segment of a name.
function barrel_stem() {
  return "api"
}

# True when the directory DIRECTORY, a path on disk, has a barrel in it.
function has_barrel(directory, __barrel, __line, __status) {
  if (!(directory in barrel_found)) {
    __barrel = directory "/" barrel_stem() ".sh"
    __status = (getline __line < __barrel)
    close(__barrel)
    barrel_found[directory] = (__status >= 0)
  }
  return barrel_found[directory]
}

# The directory on disk that REST, the path of the file being read under
# its library root, is relative to.
function library_home(rest) {
  if (FILENAME == rest) {
    return "."
  }
  return substr(FILENAME, 1, length(FILENAME) - length(rest) - 1)
}

# The directory of the module that owns the file at REST, a path under a
# library root: the nearest directory, from the file's own upward, that
# has a barrel. The file's own directory when none has.
#
#     module_directory("silt/plumbing/get.sh")  ->  "silt"
#     module_directory("silt/porcelain/get.sh") ->  "silt/porcelain"
function module_directory(rest, __own, __directory, __home) {
  __own = rest
  sub(/\/[^\/]+$/, "", __own)
  __home = library_home(rest)
  __directory = __own
  while (!has_barrel(__home "/" __directory)) {
    if (__directory !~ /\//) {
      return __own
    }
    sub(/\/[^\/]+$/, "", __directory)
  }
  return __directory
}

# The private-name prefix KEY's module binds under, or nothing when KEY is
# not a library file. A template for an entrypoint, a fixture beside its
# module and a single-function .func.sh file, which is its one function, are
# not library files.
function module_prefix(key, __rest, __dir, __base) {
  if (!under_library_root(key) || key !~ /\.sh$/) {
    return ""
  }
  if (key ~ /\.(template|fixture|func)\.sh$/) {
    return ""
  }
  if (key ~ /^interpreter\//) {
    return "__interpreter__"
  }
  __rest = without_library_root(key)
  if (__rest !~ /\//) {
    __base = __rest
    sub("\\." barrel_stem() "\\.sh$", "", __base)
    sub(/\.op\.sh$/, "", __base)
    sub(/\.sh$/, "", __base)
    gsub(/-/, "_", __base)
    return "__" __base "__"
  }
  __dir = module_directory(__rest)
  gsub(/-/, "_", __dir)
  gsub(/\//, "__", __dir)
  return "__" __dir "__"
}

# The public-name prefix KEY's module binds under: the private prefix with
# its leading __ dropped, or nothing when the file has no module path.
function public_prefix(key, __private) {
  __private = module_prefix(key)
  if (__private == "") {
    return ""
  }
  return substr(__private, 3)
}

# The prefix the variables of the function FN begin with under the module
# prefix MODULE: the module path, then the function's own name. The own name
# drops a leading __, then the module's spelling, formal (bump__) or
# informal (bump_, testing_scorecard_), then the barrel's stem.
#
#     variable_prefix("bump__plan_bump", "__bump__")               ->  __bump__plan_bump__
#     variable_prefix("bump_plan", "__bump__")               ->  __bump__plan__
#     variable_prefix("__bump_api__tag_exists", "__bump__")  ->  __bump__tag_exists__
#     variable_prefix("@map", "__structs__")                 ->  __structs__map__
function variable_prefix(fn, module, __own, __public, __informal, __last, __count, __parts) {
  __own = fn
  gsub(/[^A-Za-z0-9_]/, "_", __own)
  sub(/^_+/, "", __own)
  __public = substr(module, 3)
  __informal = __public
  gsub(/__/, "_", __informal)
  __count = split(__public, __parts, "__")
  __last = __parts[__count - 1] "_"
  if (index(__own, __public) == 1) {
    __own = substr(__own, length(__public) + 1)
  } else if (index(__own, __informal "_") == 1) {
    __own = substr(__own, length(__informal) + 2)
  } else if (index(__own, __informal) == 1) {
    __own = substr(__own, length(__informal) + 1)
  } else if (index(__own, __last "_") == 1) {
    __own = substr(__own, length(__last) + 2)
  } else if (index(__own, __last) == 1) {
    __own = substr(__own, length(__last) + 1)
  }
  if (index(__own, barrel_stem() "__") == 1) {
    __own = substr(__own, length(barrel_stem()) + 3)
  }
  return module __own "__"
}
