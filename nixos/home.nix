{
  config,
  lib,
  pkgs,
  osConfig,
  userName,
  notes-site,
  ...
}:

{
  imports = [
    ./dlsite
    ./firefox-gallery-dl
  ];

  home = {
    username = userName;
    homeDirectory = osConfig.users.users.${userName}.home;
    stateVersion = "25.11";

    packages = with pkgs; [
      fzf
      ripgrep
      fd
      bat
      eza
      lazygit
      nufmt
      go
      moonbit-bin.latest
      cf
      (writers.writePython3Bin "pixiv-bookmark" {
        libraries = [ (python3Packages.toPythonModule gallery-dl) ];
      } (builtins.readFile ./gallery-dl/pixiv_bookmark.py))
      (pkgs.callPackage ./gallery-dl/guarded.nix { })
      (pkgs.callPackage ../pkgs/gwscli { })
      (pkgs.callPackage ../pkgs/xurl { })
      notes-site.packages.${pkgs.stdenv.hostPlatform.system}.default
      obsidian
      google-chrome
      discord
      claude-code
      opencode-desktop
      goose-desktop
      antigravity-hub
      kdePackages.kate
      kdePackages.konsole
      vlc
      spotify
      stockfish
      androidenv.androidPkgs.platform-tools
    ];
  };

  programs = {
    atuin.enable = true;

    carapace.enable = true;

    direnv = {
      enable = true;
      enableNushellIntegration = true;
      nix-direnv.enable = true;
      config.global = {
        hide_env_diff = true;
        warn_timeout = "1m";
      };
    };

    firefox = {
      enable = true;
      configPath = ".config/mozilla/firefox";
    };

    gallery-dl = {
      enable = true;
      settings = lib.importJSON ./gallery-dl/config.json;
    };

    gh = {
      enable = true;
      settings.git_protocol = "https";
    };

    git = {
      enable = true;
      ignores = [ ".direnv/" ];
      settings = {
        init.defaultBranch = "main";
        user = {
          name = "wantJoy1";
          email = "wantjoy1@gmail.com";
        };
      };
    };

    helix = {
      enable = true;
      settings.theme = "base16_transparent";
    };

    nushell = {
      enable = true;
      loadSessionVariables = true;
      extraConfig = ''
        ${builtins.readFile ./nushell/custom.nu}
        ${builtins.readFile ./nushell/fanbox/fanbox_payments.nu}
      '';
      shellAliases.rebuild = "sudo nixos-rebuild switch --flake ${config.home.homeDirectory}/Documents/nix-config#${osConfig.networking.hostName}";
      environmentVariables.EDITOR = "hx";
    };

    opencode = {
      enable = true;
      settings.shell = lib.getExe config.programs.nushell.package;
    };

    plasma = {
      enable = true;
      fonts = {
        fixedWidth = {
          family = "UDEV Gothic NF";
          pointSize = 10;
        };
        general = {
          family = "Noto Sans CJK JP";
          pointSize = 10;
        };
        menu = {
          family = "Noto Sans CJK JP";
          pointSize = 10;
        };
        small = {
          family = "Noto Sans CJK JP";
          pointSize = 8;
        };
        toolbar = {
          family = "Noto Sans CJK JP";
          pointSize = 10;
        };
        windowTitle = {
          family = "Noto Sans CJK JP";
          pointSize = 10;
        };
      };
      workspace.lookAndFeel = "org.kde.breezedark.desktop";
      configFile.kxkbrc.Layout = {
        Options = "ctrl:nocaps";
        ResetOldOptions = true;
      };
      configFile.kwinrc.Wayland.InputMethod = {
        value = "/run/current-system/sw/share/applications/fcitx5-wayland-launcher.desktop";
        immutable = true;
      };
    };

    starship.enable = true;

    yt-dlp = {
      enable = true;
      extraConfig = builtins.readFile ./yt-dlp/config;
    };

    zoxide.enable = true;
  };

  xdg = {
    configFile."mimeapps.list".force = true;

    dataFile."fcitx5/skk/dictionary_list".text = lib.concatLines (
      [ "type=file,file=$FCITX_CONFIG_DIR/skk/user.dict,mode=readwrite" ]
      ++
        map
          (
            name:
            "type=file,file=${
              pkgs.skkDictionaries.${lib.toLower name}
            }/share/skk/SKK-JISYO.${name},mode=readonly"
          )
          [
            "L"
            "geo"
            "jinmei"
            "propernoun"
          ]
    );

    mimeApps =
      let
        firefox = "firefox.desktop";
      in
      {
        enable = true;
        defaultApplications = {
          "application/x-extension-htm" = firefox;
          "application/x-extension-html" = firefox;
          "application/x-extension-shtml" = firefox;
          "application/x-extension-xht" = firefox;
          "application/x-extension-xhtml" = firefox;
          "application/xhtml+xml" = firefox;
          "text/html" = firefox;
          "x-scheme-handler/chrome" = firefox;
          "x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";
          "x-scheme-handler/http" = firefox;
          "x-scheme-handler/https" = firefox;
        };
      };
  };
}
