{
  lib,
  pkgs,
  quartz,
  ...
}:

let
  notesSiteScript = pkgs.writeTextDir "notes-site" (builtins.readFile ./notes-site.nu);
  notesSite = pkgs.writeShellScriptBin "notes-site" ''
    export PATH="${
      lib.makeBinPath [
        pkgs.cf
        pkgs.coreutils
        pkgs.nodejs_latest
      ]
    }''${PATH:+:$PATH}"
    export NOTES_SITE_CACHE_KEY=${lib.escapeShellArg "${quartz}:${pkgs.nodejs_latest}"}
    export NOTES_SITE_CLOUDFLARE_CONFIG=${lib.escapeShellArg ./cloudflare.config.ts}
    export NOTES_SITE_QUARTZ_CONFIG=${lib.escapeShellArg ./quartz.config.yaml}
    export NOTES_SITE_QUARTZ_SOURCE=${lib.escapeShellArg quartz}

    exec ${lib.escapeShellArg (lib.getExe pkgs.nushell)} --no-config-file ${lib.escapeShellArg "${notesSiteScript}/notes-site"} "$@"
  '';
in
{
  home.packages = [ notesSite ];
}
