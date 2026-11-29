#!/usr/bin/env nu

def bump-patch [version: string] {
  let parts = ($version | split row "." | each { into int })
  $parts | drop 1 | append (($parts | last) + 1) | each { into string } | str join "."
}

def build-dist [ext_dir: string, version?: string] {
  do {
    cd $ext_dir
    moon check --deny-warn
    moon test
    moon build --release
  }

  let dist_dir = ($ext_dir | path join _build dist)
  rm --recursive --force $dist_dir
  mkdir $dist_dir

  let manifest = (
    open ($ext_dir | path join manifest.json)
    | if ($version != null) { update version $version } else { $in }
  )
  $"($manifest | to json --indent 2)\n" | save --force ($dist_dir | path join manifest.json)
  cp ($ext_dir | path join _build js release build gallery_dl_context.js) ($dist_dir | path join background.js)

  web-ext lint --source-dir $dist_dir
  $dist_dir
}

# firefox-gallery-dl WebExtension のビルド・AMO 署名ツール (nix develop 内で実行)
def main [] {
  help main
}

# 拡張を検証・ビルドして extension/_build/dist に出力する
def "main build" [] {
  build-dist ($env.FILE_PWD | path join extension) | ignore
}

# 拡張をビルド・AMO 署名し、gallery-dl-context.xpi と manifest.json を更新する
def "main release" [
  version?: string # 省略時は現在のバージョン末尾を自動で +1 する (例: 0.2.1 -> 0.2.2)
] {
  let ext_dir = ($env.FILE_PWD | path join extension)
  let manifest_path = ($ext_dir | path join manifest.json)
  let current = (open $manifest_path | get version)
  let next = if ($version != null) { $version } else { bump-patch $current }

  if ($next !~ '^\d+(\.\d+){1,3}$') {
    error make { msg: $"Invalid extension version: ($next)" }
  }
  if ($next == $current) {
    error make { msg: $"Version ($next) is already current; bump it for AMO signing" }
  }

  let dist_dir = (build-dist $ext_dir $next)

  print $"Releasing ($current) -> ($next)"
  let api_key = (input "AMO API key (JWT issuer): " | str trim)
  let api_secret = (input --suppress-output "AMO API secret (JWT secret): " | str trim)
  print ""
  if ($api_key | is-empty) or ($api_secret | is-empty) {
    error make { msg: "AMO API key and secret are required" }
  }

  let signed_dir = (mktemp --directory)
  try {
    with-env { WEB_EXT_API_KEY: $api_key, WEB_EXT_API_SECRET: $api_secret } {
      web-ext sign --source-dir $dist_dir --artifacts-dir $signed_dir --channel unlisted
    }
    let xpis = (glob ($signed_dir | path join "*.xpi"))
    if ($xpis | length) != 1 {
      error make { msg: $"Expected 1 signed xpi, got ($xpis | length)" }
    }
    mv --force ($xpis | first) ($env.FILE_PWD | path join gallery-dl-context.xpi)
  } finally {
    rm --recursive --force $signed_dir
  }

  let updated = (open $manifest_path | update version $next | to json --indent 2)
  $"($updated)\n" | save --force $manifest_path
}
