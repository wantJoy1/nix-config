{ lib, pkgs }:

pkgs.writeShellScriptBin "gallery-dl-guarded" ''
  export GALLERY_DL_RAW_BIN=${lib.getExe pkgs.gallery-dl}
  export GALLERY_DL_DENY_FILE=${./deny.json}
  exec ${lib.getExe pkgs.nushell} --no-config-file ${./gallery-dl-guarded.nu} "$@"
''
