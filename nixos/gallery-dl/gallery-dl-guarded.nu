#!/usr/bin/env nu

def split-url-path [path: string] {
  $path | str trim --char '/' | split row '/' | where { is-not-empty }
}

def matches-pattern [path_segments: list<string>, pattern: string] {
  let pattern_segments = (split-url-path $pattern)
  if ($pattern_segments | is-not-empty) and ($pattern_segments | last) == "*" {
    let prefix = ($pattern_segments | drop)
    ($path_segments | take ($prefix | length)) == $prefix
  } else {
    $path_segments == $pattern_segments
  }
}

def find-deny-pattern [url: record, rules: list] {
  let path_segments = (split-url-path $url.path)

  for rule in $rules {
    if not ($url.host in $rule.hosts) { continue }
    let matched_patterns = ($rule.deny | where {|pattern| matches-pattern $path_segments $pattern })
    if ($matched_patterns | is-not-empty) { return ($matched_patterns | first) }
  }
  null
}

def --wrapped main [...arguments: string] {
  let deny_file = ($env.GALLERY_DL_DENY_FILE? | default "")
  if ($deny_file | is-empty) or not ($deny_file | path exists) {
    print --stderr $"deny file not found: ($deny_file)"
    exit 1
  }
  let rules = (open --raw $deny_file | from json)

  for argument in $arguments {
    let parsed_url = (try { $argument | url parse } catch { null })
    if $parsed_url != null and ($parsed_url.scheme in ["http", "https"]) and ($parsed_url.host | is-not-empty) {
      let matched_pattern = (find-deny-pattern $parsed_url $rules)
      if $matched_pattern != null {
        print --stderr $"blocked by deny rule ($matched_pattern)"
        exit 1
      }
    }
  }

  let command = ($env.GALLERY_DL_RAW_BIN? | default "gallery-dl")
  exec $command ...$arguments
}
