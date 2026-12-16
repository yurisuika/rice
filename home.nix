{ lib, config, inputs, pkgs, ... }:

let
  systemFont = "GeistMono NF";
  backgroundOpacity = 0.8;
  blurCutoff = 0.1;
  cornerRadius = 8;
  sharedPadding = 8;
  windowGap = 24;

  extensions = inputs.nix-vscode-extensions.extensions.${pkgs.stdenv.hostPlatform.system};

  discordo-latest = pkgs.discordo.overrideAttrs (oldAttrs: {
    version = "unstable-${inputs.discordo-src.lastModifiedDate or "git"}";
    src = inputs.discordo-src;
    vendorHash = "sha256-7M1jZvuhT58TwcXe78TOuwWh6yRIfmcGgP+2P8ssv2A=";

    nativeBuildInputs = (oldAttrs.nativeBuildInputs or [ ]) ++ [
      pkgs.makeWrapper
    ];

    postFixup = (oldAttrs.postFixup or "") + ''
      wrapProgram $out/bin/discordo \
        --prefix LD_LIBRARY_PATH : "${pkgs.lib.makeLibraryPath [
          pkgs.alsa-lib
          pkgs.libpulseaudio
        ]}"
    '';
  });

  crabseek = pkgs.rustPlatform.buildRustPackage rec {
    pname = "crabseek";
    version = "unstable-${inputs.crabseek.lastModifiedDate or "git"}";

    src = pkgs.fetchFromGitHub {
      owner = "aronkv";
      repo = "crabseek";
      rev = "main";
      hash = "sha256-ARWj/DGswVS6gXGWvXhZUaH6qyDXUa8y0MS5q+KBEzQ=";
    };

    cargoHash = "sha256-b0ZD0QopQLF1hQ5pWkecwkX3aA5r1i8oI+dIuh5xOFI=";
    doCheck = false;

    meta = with pkgs.lib; {
      description = "Fast, keyboard-driven Soulseek client for the terminal, written in Rust";
      homepage = "https://github.com";
      license = licenses.mit;
      mainProgram = "crabseek";
    };
  };

  # mangap = pkgs.buildGoModule rec {
  #   pname = "mangap";
  #   version = "0.1.1";

  #   src = pkgs.fetchFromGitHub {
  #     owner = "hongnoul";
  #     repo = "mangap";
  #     rev = "v${version}";
  #     hash = "sha256-eUOhmA4zNn3WXSW90p420GhrlDZacZ5mTBAwwHoVi20=";
  #   };

  #   vendorHash = null;
  #   doCheck = false;
  # };

in
{
  imports = [
    inputs.nixvim.homeModules.nixvim
    inputs.luciole.homeModules.default
    inputs.umbriel.homeModules.default
    inputs.scrob.homeModules.default
    inputs.nyaa.homeManagerModule
    inputs.artcraft.homeManagerModules.default
  ];

  home.shellAliases = {
    stig = "stig 2>/dev/null";
  };

  home.username = "yuri";
  home.homeDirectory = "/home/yuri";

  home.enableNixpkgsReleaseCheck = false;

  home.sessionVariables = {
    MODRINTH_TOKEN = "$(cat ${config.age.secrets.modrinth-token.path})";
    CURSEFORGE_TOKEN = "$(cat ${config.age.secrets.curseforge-token.path})";
    GIT_ASKPASS = "";
    QT_QPA_PLATFORMTHEME = "qt6ct";
    QT_SCALE_FACTOR_ROUNDING_POLICY = "RoundPreferFloor";
    XDG_CONFIG_HOME = "${config.home.homeDirectory}/.config";
  };

  systemd.user.sessionVariables = {
    XDG_CONFIG_HOME = "${config.home.homeDirectory}/.config";
  };

  home.packages = with pkgs; [
    adw-gtk3
    age
    aseprite
    astroterm
    bottles
    brightnessctl
    cbirds
    cmatrix
    crabseek
    # discordo # See below
    discordo-latest
    dust
    evince
    github-desktop
    gnomeExtensions.user-themes
    gradle
    grim
    htop
    hyfetch
    imagemagick
    jetbrains.idea
    krita
    lazygit
    libnotify
    lm_sensors
    loupe
    # mangap # Really don't need it
    # miniaudio
    mpc
    musicpresence
    # musikcube # It's... meh
    ncdu
    neo
    nwg-look
    nicotine-plus
    nil
    nixpkgs-fmt
    numbat
    oneko
    pciutils
    pfetch
    pipes
    playerctl
    prismlauncher
    puddletag
    pulse-visualizer
    python3
    python3Packages.huggingface-hub
    # pywal # Use 16 to get stuff actually working
    pywal16
    pywalfox-native
    qview
    satty
    slurp
    # steam-tui # Using flake for latest
    steamcmd
    stig
    swayimg
    qt6Packages.qt6ct libsForQt5.qt5ct
    # themechanger
    # themix-gui
    tremc # Prefer stig
    ueberzugpp
    upscayl
    usbutils
    vanilla-dmz
    wineWow64Packages.waylandFull
    winetricks
    wl-clipboard
    wl-screenrec
    yt-dlp
    zip unzip p7zip # All the zips

    # inputs.clip-studio-paint.packages.${pkgs.stdenv.hostPlatform.system}.clip-studio-paint-v4
    inputs.hytale-launcher.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.nekofetch.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.steam-tui.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.sable.packages.${pkgs.stdenv.hostPlatform.system}.sable-desktop

    (writeShellApplication { # Allows playing Steam games with fuzzy search using `steam-pick`
      name = "steam-pick";
      runtimeInputs = [ fzf gawk gnugrep coreutils ];
      text = ''
        STEAM_APPS="$HOME/.local/share/Steam/steamapps"

        if [ ! -d "$STEAM_APPS" ]; then
          echo "Steam library not found at $STEAM_APPS"
          exit 1
        fi

        selection=$(
          for manifest in "$STEAM_APPS"/appmanifest_*.acf; do
            [ -e "$manifest" ] || continue
            appid=$(awk -F'"' '/"appid"/ {print $4; exit}' "$manifest")
            name=$(awk -F'"' '/"name"/ {print $4; exit}' "$manifest")
            printf "%s\t%s\n" "$name" "$appid"
          done |
            grep -Ev '^(Proton |Steam Linux Runtime|Steamworks Common)' |
            sort -f |
            fzf --delimiter=$'\t' --with-nth=1 --prompt="Launch Steam game > " --height=40% --reverse
        )

        [ -z "$selection" ] && exit 0

        appid=$(printf "%s" "$selection" | cut -f2)
        name=$(printf "%s" "$selection" | cut -f1)

        echo "Launching $name ($appid)..."
        nohup steam -silent "steam://rungameid/$appid" >/dev/null 2>&1 &
      '';
    })
  ];

  home.pointerCursor = {
    enable = true;

    package = pkgs.vanilla-dmz;
    name = "Vanilla-DMZ";
    # size = 24;

    gtk.enable = true;
    x11.enable = true;
  };

  xdg.configFile."OpenTabletDriver/settings.json".text = builtins.toJSON {
    Profiles = [
      {
        Tablet = "Wacom Intuos Pro M"; # Must match exact name in otd-gui
        OutputMode = {
          Path = "OpenTabletDriver.Desktop.Output.LinuxArtistMode";
          Settings = [ ];
          Enable = true;
        };
        # Paste the remaining Display, Tablet, and Bindings blocks from your saved JSON
      }
    ];
  };

  gtk = {
    enable = true; # Required for home.pointerCursor.gtk.enable to take effect
    # iconTheme = {
    #   name = "Papirus-Dark"; # or "Papirus" or "Papirus-Light"
    #   package = pkgs.papirus-icon-theme;
    # };
    # theme = {
    #   name = "WhiteSur-Dark";
    #   package = pkgs.whitesur-gtk-theme;
    # };
    iconTheme = {
      name = "WhiteSur-dark";
      package = pkgs.whitesur-icon-theme;
    };
    # gtk4.extraConfig = {
    #   gtk-application-prefer-dark-theme = 1;
    # };


    # gtk3.extraConfig = {
    #   gtk-decoration-layout = "close,minimize,maximize:";
    # };

    # gtk4.extraConfig = {
    #   gtk-decoration-layout = "close,minimize,maximize:";
    # };
  };

  xdg.configFile."gtk-3.0/noctalia-extensions/macos-buttons.css".text = ''
    headerbar,
    .titlebar {
      min-height: 28px;
      padding-top: 0;
      padding-bottom: 0;
      border-spacing: 8px;
    }

    headerbar button,
    headerbar entry,
    .titlebar button,
    .titlebar entry {
      min-height: 20px;
      margin-top: 2px;
      margin-bottom: 2px;
    }

    headerbar button.titlebutton,
    .titlebar button.titlebutton {
      min-width: 14px;
      min-height: 14px;
      padding: 0;
      margin: 10px 0px;
      border-radius: 9999px;
      color: transparent;
    }

    headerbar button.titlebutton image,
    .titlebar button.titlebutton image {
      opacity: 0;
    }

    headerbar button.titlebutton:hover image,
    .titlebar button.titlebutton:hover image {
      opacity: 1;
      color: rgba(0, 0, 0, 0.65);
    }

    headerbar button.titlebutton.close,
    .titlebar button.titlebutton.close {
      background-color: #ff5f56;
    }

    headerbar button.titlebutton.minimize,
    .titlebar button.titlebutton.minimize {
      background-color: #ffbd2e;
    }

    headerbar button.titlebutton.maximize,
    .titlebar button.titlebutton.maximize {
      background-color: #27c93f;
    }

    headerbar button.titlebutton:backdrop,
    .titlebar button.titlebutton:backdrop {
      background-color: #555555;
    }
  '';

  xdg.configFile."gtk-4.0/noctalia-extensions/macos-buttons.css".text = ''
    headerbar {
      min-height: 28px;
      padding-top: 0;
      padding-bottom: 0;
      border-spacing: 0px;
    }

    headerbar > windowhandle > box {
      min-height: 28px;
      padding-top: 0;
      padding-bottom: 0;
    }

    headerbar button,
    headerbar entry {
      min-height: 20px;
      margin-top: 2px;
      margin-bottom: 2px;
    }

    windowcontrols {
      border-spacing: 8px;
    }

    windowcontrols > button {
      min-width: 14px;
      min-height: 14px;
      padding: 0;
      margin: 10px 0px;
      border-radius: 9999px;
      background-image: none;
    }

    windowcontrols > button > image {
      opacity: 0;
      padding: 0;
    }

    windowcontrols > button:hover > image {
      opacity: 1;
      color: rgba(0, 0, 0, 0.65);
    }

    windowcontrols > button.close {
      background-color: #ff5f56;
    }

    windowcontrols > button.minimize {
      background-color: #ffbd2e;
    }

    windowcontrols > button.maximize {
      background-color: #27c93f;
    }

    windowcontrols > button:backdrop {
      background-color: #555555;
    }
  '';

  # xdg.configFile."gtk-3.0/gtk.css".text = ''
  #   @import url("noctalia.css");
  #   @import url("noctalia-extensions/macos-buttons.css");
  # '';

  # xdg.configFile."gtk-4.0/gtk.css".text = ''
  #   @import url('libadwaita.css');
  #   @import url('libadwaita-tweaks.css');

  #   @import url("noctalia.css");
  #   @import url("noctalia-extensions/macos-buttons.css");
  # '';

  # home.file.".config/gtk-4.0/assets".source = "${pkgs.whitesur-gtk-theme}/share/themes/WhiteSur-Dark/gtk-4.0/assets";
  # home.file.".config/gtk-4.0/gtk.css".source = "${pkgs.whitesur-gtk-theme}/share/themes/WhiteSur-Dark/gtk-4.0/gtk.css";
  # home.file.".config/gtk-4.0/gtk-dark.css".source = "${pkgs.whitesur-gtk-theme}/share/themes/WhiteSur-Dark/gtk-4.0/gtk-dark.css";

  dconf.settings = {
    "org/gnome/desktop/wm/preferences" = {
      button-layout = "close,maximize,minimize:";
    };
  #   "org/gnome/desktop/interface" = {
  #     color-scheme = "prefer-dark";
  #     gtk-theme = "WhiteSur-Dark";
  #   };
  #   "org/gnome/shell" = {
  #     disable-user-extensions = false;
  #     enabled-extensions = [
  #       "user-theme@gnome-shell-extensions.gcampax.github.com"
  #     ];
  #   };
  #   "org/gnome/shell/extensions/user-theme" = {
  #     name = "WhiteSur-Dark";
  #   };
  };

  qt = {
    enable = true;
    platformTheme.name = "qt6ct";
    style.name = "breeze";
  };

  services.cliphist.enable = true;

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "yurisuika";
        email = "7410303+yurisuika@users.noreply.github.com";
        init.defaultBranch = "main";
        pull.rebase = true;
      };
    };
  };

  programs.git-credential-oauth.enable = true;

  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = [ "dev.noctalia.luciole.desktop" ];

      "video/mp4" = [ "umpv.desktop" ];
      "video/x-matroska" = [ "umpv.desktop" ];
      "video/webm" = [ "umpv.desktop" ];

      "audio/mpeg" = [ "umpv.desktop" ];
      "audio/flac" = [ "umpv.desktop" ];

      "image/jpeg" = "org.gnome.Loupe.desktop";
      "image/png" = "org.gnome.Loupe.desktop";
      "image/gif" = "org.gnome.Loupe.desktop";
      "image/webp" = "org.gnome.Loupe.desktop";
      "image/svg+xml" = "org.gnome.Loupe.desktop";
      "image/bmp" = "org.gnome.Loupe.desktop";
      "image/tiff" = "org.gnome.Loupe.desktop";
      "image/avif" = "org.gnome.Loupe.desktop";
      "image/heic" = "org.gnome.Loupe.desktop";
      "image/jxl" = "org.gnome.Loupe.desktop";
    };
  };

  age = {
    identityPaths = [ "${config.home.homeDirectory}/.ssh/agenix" ];

    secrets.modrinth-token.file = ./secrets/modrinth-token.age;

    secrets.curseforge-token.file = ./secrets/curseforge-token.age;
  };

  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      window-width = 64;
      window-height = 16;
      working-directory = "inherit";
      theme = "noctalia";
      font-family = systemFont;
      font-size = 12;
      gtk-custom-css = "~/.config/ghostty/custom.css";
      window-padding-balance = "equal";
      window-padding-x = sharedPadding;
      window-padding-y = sharedPadding;
      adjust-cell-height = 1;
      background-opacity = backgroundOpacity;
      gtk-titlebar = false;
      window-decoration = "server";
    };
  };

  programs.wezterm = {
    enable = true;
    package = pkgs.wezterm;
    settings = {
      color_scheme = "Noctalia";
      font_size = 12.0;
      window_background_opacity = 0.5;
      hide_tab_bar_if_only_one_tab = true;
      window_padding = {
        left = 0;
        right = 0;
        top = 0;
        bottom = 0;
      };
    };
    extraConfig = ''
      return config
    '';
  };

  programs.fish = {
    enable = true;
    interactiveShellInit = ''
      set -g fish_greeting
      set -U pure_symbol_prompt "❯"
      set -U pure_enable_git true
    '';
  };

  programs.fastfetch = {
    enable = true;
    settings = {
      logo = {
        type = "file";
        source = "${/run/media/yuri/Data/nix/ascii/kawaii001.txt}";
        padding = {
          right = 2;
        };
      };
      modules = [
        "title"
        { type = "os"; key = "os"; format = "{name}"; }
        { type = "kernel"; key = "kernel"; format = "{release}"; }
        { type = "shell"; key = "shell"; format = "{pretty-name}"; }
        { type = "wm"; key = "wm"; format = "{pretty-name}"; }
        { type = "terminal"; key = "term"; format = "{pretty-name}"; }
        { type = "terminalfont"; key = "font"; format = "{name}"; }
        { type = "cpu"; key = "cpu"; format = "{name}"; }
        { type = "gpu"; key = "gpu"; hideType = "integrated"; format = "{vendor} {name}"; }
        { type = "memory"; key = "mem"; format = "{used} / {total}"; }
        # "swap"
        # {
        #   type = "disk";
        #   key = "Disk 1";
        #   folders = "/";
        #   percent.type = [ "num" "bar" ];
        #   format = "{size-percentage-bar} {size-used} / {size-total}";
        # }
        # {
        #   type = "disk";
        #   key = "Disk 2";
        #   folders = "/run/media/yuri/Media";
        #   percent.type = [ "num" "bar" ];
        #   format = "{size-percentage-bar} {size-used} / {size-total}";
        # }
        # {
        #   type = "disk";
        #   key = "Disk 3";
        #   folders = "/run/media/yuri/Software";
        #   percent.type = [ "num" "bar" ];
        #   format = "{size-percentage-bar} {size-used} / {size-total}";
        # }
        # {
        #   type = "disk";
        #   key = "Disk 4";
        #   folders = "/run/media/yuri/Work";
        #   percent.type = [ "num" "bar" ];
        #   format = "{size-percentage-bar} {size-used} / {size-total}";
        # }
        # {
        #   type = "disk";
        #   key = "Disk 5";
        #   folders = "/run/media/yuri/Data";
        #   percent.type = [ "num" "bar" ];
        #   format = "{size-percentage-bar} {size-used} / {size-total}";
        # }
        # "break"
        { type = "colors"; symbol = "circle"; paddingLeft = 0; }
      ];
    };
  };

  programs.neovim = {
    enable = false;
    defaultEditor = true;
    vimAlias = true;
    viAlias = true;

    plugins = [
      pkgs.vimPlugins.base16-nvim
    ];

    initLua = ''
      vim.opt.termguicolors = true
      vim.opt.number = true
      vim.opt.tabstop = 2
      vim.opt.shiftwidth = 2
      vim.opt.softtabstop = 2
      vim.opt.expandtab = true

      local function reload_matugen()
        package.loaded["matugen"] = nil
        local ok, matugen = pcall(require, "matugen")
        if ok and type(matugen.setup) == "function" then
          matugen.setup()
        end
      end

      -- Load on startup
      reload_matugen()

      -- Auto-reload live whenever Noctalia overwrites ~/.config/nvim/lua/matugen.lua
      local watcher = vim.uv.new_fs_event()
      if watcher then
        local lua_dir = vim.fn.expand("~/.config/nvim/lua")
        watcher:start(lua_dir, {}, vim.schedule_wrap(function(err, filename)
          if not err and filename == "matugen.lua" then
            reload_matugen()
          end
        end))
      end
    '';
  };

  programs.nixvim = {
    enable = true;
    defaultEditor = true;

    opts = {
      termguicolors = true;
      number = true;
      tabstop = 2;
      shiftwidth = 2;
      softtabstop = 2;
      expandtab = true;
    };

    plugins.transparent = {
      enable = true;
      settings = {
        extra_groups = [
          "NormalFloat"
          "FloatBorder"
          "NvimTreeNormal"
          "TelescopeNormal"
          "TelescopeBorder"
          "StatusLine"
          "StatusLineNC"
        ];
      };
    };

    extraPlugins = [
      pkgs.vimPlugins.base16-nvim
    ];

    extraConfigLua = ''
      local function clear_bg()
        -- Re-trigger transparent.nvim if loaded
        pcall(vim.cmd, "TransparentEnable")

        -- Ensure base16-nvim specific groups are also cleared
        local groups = {
          "Normal",
          "NormalNC",
          "NormalFloat",
          "FloatBorder",
          "SignColumn",
          "LineNr",
          "FoldColumn",
          "EndOfBuffer",
          "StatusLine",
          "StatusLineNC",
        }
        for _, group in ipairs(groups) do
          vim.api.nvim_set_hl(0, group, { bg = "none" })
        end
      end

      local function reload_matugen()
        package.loaded["matugen"] = nil
        local ok, matugen = pcall(require, "matugen")
        if ok and type(matugen.setup) == "function" then
          matugen.setup()
          clear_bg()
        end
      end

      -- Load on startup
      reload_matugen()

      -- Auto-reload live whenever Noctalia overwrites ~/.config/nvim/lua/matugen.lua
      local watcher = vim.uv.new_fs_event()
      if watcher then
        local lua_dir = vim.fn.expand("~/.config/nvim/lua")
        watcher:start(lua_dir, {}, vim.schedule_wrap(function(err, filename)
          if not err and filename == "matugen.lua" then
            reload_matugen()
          end
        end))
      end
    '';
  };

  programs.ranger = {
    enable = true;
    extraPackages = with pkgs; [
      file
    ];
    settings = {
      use_preview_script = true;
      preview_files = true;
      preview_images_method = "kitty";
    };
  };

  programs.bat = {
    enable = true;
    config.theme = "ansi";
  };

  programs.nyaa = {
    enable = true;
    download_client = "Transmission";

    client.transmission = {
      base_url = "http://localhost:9090/transmission/rpc";
      use_magnet = false;
    };
  };

  # Using Music Presence instead
  # services.mpd-discord-rpc = {
  #   enable = true;
  #   settings = {
  #     hosts = [ "127.0.0.1:6600" ];
  #     format = {
  #       details = "$title";
  #       state = "$artist - $album";
  #       timestamp = "elapsed";
  #     };
  #   };
  # };


  systemd.user.services.musicpresence = {
    Unit = {
      Description = "Music Presence Discord Rich Presence";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };

    Service = {
      ExecStart = "${pkgs.musicpresence}/bin/musicpresence";
      Restart = "on-failure";
      RestartSec = 5;
    };

    Install = {
      WantedBy = [ "graphical-session.target" ];
    };
  };

  services.mpd = {
    enable = true;
    musicDirectory = "/home/yuri/Music";

    network = {
      listenAddress = "any";
      startWhenNeeded = false;
    };
  };

  services.mpd-mpris = {
    enable = true;
    # Optional settings:
    settings = {
      # host = "127.0.0.1";
      # port = 6600;
      # instance-name = "desktop";
      # pwd-file = "/run/secrets/mpd-password";
    };
  };

  services.scrob = {
    enable = true;
    config = {
      min_duration_seconds = 0.0;
      min_elapsed = 0.5;
      timeout_seconds = 240.0;
    };
  };

  programs.ncmpcpp = {
    enable = true;
    package = pkgs.ncmpcpp.override { visualizerSupport = true; };
    settings = {
      ncmpcpp_directory = "/home/yuri/.config/ncmpcpp";
      lyrics_directory = "/home/yuri/.config/ncmpcpp/lyrics";
      mpd_host = "localhost";
      mpd_port = "6600";
      mpd_connection_timeout = 60;
      visualizer_data_source = "/tmp/mpd.fifo";
      visualizer_output_name = "my_fifo";
      visualizer_in_stereo = "yes";
      visualizer_type = "ellipse";

      song_list_format = "{$8%a $8_ $2}{%t}$R{%l}";
      song_status_format = "$2%t$8 on $2%b $8by $2%a$8";
      statusbar_color = "white";
      visualizer_color = "red";
      header_visibility = "no";
      statusbar_visibility = "yes";
      colors_enabled = "yes";
      now_playing_prefix = "_ ";
      now_playing_suffix = "";
      autocenter_mode = "yes";
      centered_cursor = "yes";
      progressbar_look = "── ";
      titles_visibility = "no";
      mouse_support = "yes";
      mouse_list_scroll_whole_page = "yes";
      discard_colors_if_item_is_selected = "yes";
      progressbar_color = "red";
      progressbar_elapsed_color = "white";
      visualizer_look = "●|";
      ignore_leading_the = "yes";

      # playlist_display_mode = "classic";
    };
  };

  programs.rmpc = {
    enable = true;
    config = ''
      #![enable(implicit_some)]
      #![enable(unwrap_newtypes)]
      #![enable(unwrap_variant_newtypes)]
      (
        address: "127.0.0.1:6600",
        keybinds: (
          global: {
            "Y": ExternalCommand(
              command: ["sh", "-c", "${pkgs.rmpc}/bin/rmpc albumart -o /tmp/rmpc_cover.jpg && ${pkgs.wl-clipboard}/bin/wl-copy < /tmp/rmpc_cover.jpg"],
              description: "Copy album art to clipboard",
            ),
          },
        ),
      )
    '';
  };

  services.jellyfin-mpv-shim = {
    enable = true;
    package = pkgs.jellyfin-mpv-shim;
    mpvConfig = {
      fs = "yes";
      profile = "gpu-hq";
    };
    mpvBindings = {
      "WHEEL_UP" = "add volume 5";
      "WHEEL_DOWN" = "add volume -5";
    };
    settings = {
      # Declarative overrides written to $XDG_CONFIG_HOME/jellyfin-mpv-shim/conf.json
    };
  };

  programs.mpv = {
    enable = true;
    config = {
      save-watch-history = true;
      screenshot-directory = "~/Pictures/Screenshots/Linux";
      keep-open = "yes"; # or "always" to stay open even on playlist end / loop
      osc = "no";
      border = "no";
    };

    scripts = with pkgs.mpvScripts; [
      # uosc
      modernz
      mpris
      thumbfast
    ];

    scriptOpts = {
      context_menu = {
        scale_with_window = false;
        # Optional: set a fixed base font size (default is 14)
        # font_size = 14;
      };
      modernz = {
        idlescreen = "no"; # Disable ModernZ's built-in vector logo
        icon_theme = "fluent";
        layout = "modern";
      };
    };
  };

  programs.iamb = {
    enable = true;

    settings = {
      default_profile = "personal";

      profiles.personal = {
        user_id = "@yurisuika:4d2.org";
        # url = "https://matrix.example.com"; # Optional: Only needed if your homeserver domain differs from your user_id
      };

      settings = {
        notifications.enabled = true;
        image_preview = {
          protocol = {
            type = "kitty";
            size = { width = 66; height = 10; };
          };
        };

        sort.rooms = [ "favorite" "lowpriority" "unread" "name" ];
      };
    };
  };

  xdg.configFile."discordo/config.toml".source = (pkgs.formats.toml { }).generate "discordo-config" {
    ui = {
      members_tree.visible = false;

      messages_list = {
        image_protocol = "kitty"; # Options: "auto", "kitty", or "halfblocks"
        compact = true;

        attachments = {
          preview = true;
          show_links = true;
          allowed_mime_types = [ "image/*" "video/*" "audio/*" ];
        };

        avatars = {
          preview = true;
          height = 1;
        };
      };
    };
  };

  programs.vesktop = {
    enable = true;

    # settings = {
    #   arRPC = true;
    # };

    vencord.mutableSettings = true; # Merges Nix settings into a writable JSON file so UI changes stick

    vencord.settings = {
      autoUpdate = true;
      autoUpdateNotification = true;
      notifyAboutUpdates = true;

      plugins = {
        AddAttachments.enabled = true;
        AlwaysAnimate.enabled = true;
        ClearURLs.enabled = true;
        ColorSighted.enabled = false;
        DirectFileDownload.enabled = true;
        FakeNitro.enabled = true;
        FixYoutubeEmbeds.enabled = true;
        GifPaste.enabled = true;
        IrcColors.enabled = false;
        NoProfileThemes.enabled = true;
        oneko.enabled = false;
        SilentMessageToggle.enabled = true;
        SilentTypine.enabled = true;
        TypingIndicator.enabled = true;
        VoiceDownload.enabled = true;
        VoiceMessages.enabled = true;
        VolumeBooster.enabled = true;
      };
    };
  };

  programs.artcraft = {
    enable = true;
    apps = [ "photocraft" "soundcraft" ];
  };

  # xdg.configFile."VSCodium/User/settings.json".force = true;

  programs.vscodium = {
    enable = true;
    package = pkgs.vscodium.fhs;
    # profiles.default = {
    #   extensions = [
    #     extensions.open-vsx.noctalia.noctaliatheme
    #     extensions.open-vsx.jnoortheen.nix-ide
    #   ];
    #   userSettings = {
    #     "workbench.colorTheme" = "NoctaliaTheme";
    #   };
    # };
  };

  programs.zed-editor = {
    enable = true;
    package = pkgs.zed-editor;
    defaultEditor = false;

    extraPackages = with pkgs; [
      nixd
      alejandra
    ];

    extensions = [
      "nix"
      "toml"
    ];

    userSettings = {
      vim_mode = false;
      ui_font_size = 14;
      buffer_font_size = 12;
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      theme = {
        mode = "system";
        dark = "Noctalia";
        light = "Noctalia";
      };
    };

    mutableUserSettings = true;
  };

  xdg.configFile."tremc/settings.cfg".source = ./configs/tremc/settings.cfg;
  xdg.configFile."stig/rc".source = ./configs/stig/rc;

  programs.starship = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      add_newline = false;
      format = "$all$character";
    };
  };

  programs.fzf = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.eza = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.ripgrep.enable = true;

  xdg.configFile."noctalia/templates/stig.theme".source = ./configs/noctalia/templates/stig.theme;
  xdg.configFile."noctalia/templates/modernz.conf".source = ./configs/noctalia/templates/modernz.conf;
  xdg.configFile."noctalia/templates/oneechan.json".source = ./configs/noctalia/templates/oneechan.json;
  # xdg.configFile."noctalia/templates/oneechan-stylus.json".source = ./configs/noctalia/templates/oneechan-stylus.json;
  # xdg.configFile."noctalia/templates/oneechan-stylus.css".source = ./configs/noctalia/templates/oneechan-stylus.css;
  xdg.configFile."noctalia/templates/sable-dark.css".source = ./configs/noctalia/templates/sable-dark.css;
  xdg.configFile."noctalia/templates/vesktop.css".source = ./configs/noctalia/templates/vesktop.css;

  # xdg.configFile."noctalia/templates.toml".source = ./configs/noctalia/templates.toml;

  programs.noctalia = {
    enable = true;

    settings = {
      plugins = {
        enabled = [
          "dotnetrob/cat"
          "noctalia/kaomoji"
          "noctalia/notes"
          "noctalia/timer"
          "oldirtty/color_picker"
          "yuuto/calculator"

          "noctalia/umbriel-companion"
          "barrulus/umbriel-shaders"
          # "0rz0rz0rz/umbriel-settings"
          # "muhammadessam/umbriel-monitor-control"
          "prponkshe/umbriel-displays"
          "omerfuyar/screen-control"

          # "amaurisd97/screen-capture"
          "h-jangra/region-recorder"
          # "crian/screenshot-menu"
          # "alexander/screen-toolkit"
          "noctalia/screen_recorder"
        ];
        source = [
          {
            name = "official";
            kind = "path";
            location = "${inputs.noctalia-plugins}";
            enabled = true;
          }
          {
            name = "community";
            kind = "path";
            location = "${inputs.noctalia-community-plugins}";
            enabled = true;
          }
        ];
      };

      theme = {
        # mode = "dark";
        # source = "community";
        # builtin = "Macaron";
        templates = {
          enable_builtin_templates = true;
          builtin_ids = [
            "ghostty"
            "gtk3"
            "gtk4"
            "luciole"
            "umbriel"
            "qt"
            "wezterm"
          ];
          enable_community_templates = true;
          community_ids = [
            "bat"
            "discord"
            "eza"
            "fastfetch"
            "fzf"
            "neovim"
            "prismlauncher"
            "pywalfox"
            "sable"
            "starship"
            "steam"
            "vscode"
            "zed"
          ];
          user = {
            stig = {
              input_path = "${config.xdg.configHome}/noctalia/templates/stig.theme";
              output_path = "${config.xdg.configHome}/stig/noctalia.theme";
            };
            modernz = {
              input_path = "${config.xdg.configHome}/noctalia/templates/stig.theme";
              output_path = "${config.xdg.configHome}/stig/noctalia.theme";
            };
            oneechan = {
              input_path = "${config.xdg.configHome}/noctalia/templates/oneechan.json";
              output_path = "${config.xdg.configHome}/noctalia/oneechan.json";
            };
            # oneechan = {
            #   input_path = "${config.xdg.configHome}/noctalia/templates/oneechan-stylus.json";
            #   output_path = "${config.xdg.configHome}/noctalia/oneechan-stylus.json";
            # };
            # oneechan-stylus = {
            #   input_path = "${config.xdg.configHome}/noctalia/templates/oneechan-stylus.css";
            #   output_path = "${config.xdg.cacheHome}/oneechan-stylus.user.css";
            # };
            sable = {
              input_path = "${config.xdg.configHome}/noctalia/templates/sable-dark.css";
              output_path = "${config.xdg.cacheHome}/noctalia/sable/noctalia-dark.sable.css";
            };
            vesktop = {
              input_path = "${config.xdg.configHome}/noctalia/templates/vesktop.css";
              output_path = "${config.xdg.configHome}/vesktop/themes/noctalia-current.theme.css";
            };
          };
        };
      };

      wallpaper = {
        enabled = true;
        default.path = "/home/yuri/Pictures/Waifus/_mascot/wall/debu.png";
      };

      accessibility = {
        font_scale = 1;
      };

      shell = {
        show_location = false;
        polkit_agent = true;
        polkit_colorize_icons = true;
        avatar_path = "/home/yuri/Pictures/Waifus/Yuru Yuri/cnyvegosq6dy.jpg";
        font_family = systemFont;
        colorize_icons = true;
        screen_time_colorize_icons = true;
        settings_window_translucent = true;
        shadow = {
          alpha = 0.0; # Default is 0.55
          direction = "down";
        };
        umbriel_audio_provider_enabled = true;
        panel = {
          transparency_mode = "glass"; # Options: "solid", "soft", "glass"
          shadow = false;
          session_placement = "floating";
          session_position = "center";
          control_center_placement = "floating";
          control_center_position = "center";
          wallpaper_placement = "floating"; # "attached", "floating"
          wallpaper_position = "center";
          floating_offset = windowGap;
        };
        launcher = {
          colorize_icons = true;
        };
        greeter_sync = {
          auto_sync = true;
          colorize_icons = true;
        };
        window_switcher = {
          style = "grid"; # Options: "carousel", "compact", "grid", "icons"
          mru = true;         # Sort by most recently used
          colorize_icons = true;
          # current_workspace_only = true;
          show_all_outputs = false;
        };
        screenshot = {
          directory = "/home/yuri/Pictures/Screenshots/Linux";
        };
      };

      bar.default = {
        background_opacity = backgroundOpacity;
        compositor_blur = true;
        shadow = false;
        contact_shadow = false;
        thickness = 36;
        capsule_border_width = 0.0;
        capsule_opacity = backgroundOpacity;
        capsule_padding = sharedPadding;
        capsule_radius = cornerRadius;
        capsule_thickness = 1.0;
        padding = sharedPadding;
        radius = cornerRadius;
        margin_ends = windowGap;
        margin_edge = windowGap;
        start = [
          # "launcher"
          # "wallpaper"
          # "prponkshe/umbriel-displays:bar"
          # "barrulus/umbriel-shaders:shaders-bar"
          "workspaces"
        ];
        center = [
          "clock"
        ];
        end = [
          "media"
          "tray"
          "screenshot"
          # "crian/screenshot-menu:button"
          "h-jangra/region-recorder:widget"
          # "recorder"
          "clipboard"
          "oldirtty/color_picker:widget"
          "yuuto/calculator:bar"
          # "alexander/screen-toolkit:widget"
          "umbriel_layout"
          "notifications"
          "audio_visualizer"
          # "network"
          # "bluetooth"
          # "volume"
          # "brightness"
          # "battery"
          # "control-center"
          # "session"
        ];
      };

      audio = {
        colorize_icons = true;
      };

      notification = {
        position = "top_right";
        offset_x = windowGap;
        offset_y = windowGap;
        background_opacity = backgroundOpacity;
        compositor_blur = true;
        colorize_icons = true;
      };

      osd = {
        position = "top_right";
        offset_x = windowGap;
        offset_y = windowGap;
        background_opacity = backgroundOpacity;
        compositor_blur = true;
        hide_delay_ms = 5000;
      };

      dock = {
        shadow = false;
        icon_shadow = false;
        background_opacity = backgroundOpacity;
        compositor_blur = true;
      };

      widget = {
        media = {
          max_length = 640;
          art_size = 16;
          hide_album_art = true;
          hide_when_no_media = true;
          hide_when_idle = true;
          title_scroll = "on_hover";
        };

        tray = {
          drawer = true;
          colorize_icons = true;
          icon_type = "symbolic";
          detached_panel = true;
          drawer_columns = 3;
          drawer_item_size = 20;
          drawer_background_opacity = 0.85;
      };

        network = {
          show_label = false;
        };

        audio_visualizer = {
          show_when_idle = true;
        };

        umbriel_layout = {
          type = "noctalia/umbriel-companion:bar";
          # Optional widget display settings:
          # show_layout_name = true;
          # show_workspace_name = false;
          # scroll_cycles_layout = true;
        };
      };

      plugin_settings = {
        "noctalia/umbriel-companion" = {
          panel_placement = "floating";
          panel_position = "center";
          panel_layer = "overlay";
          panel_open_near_click = false;
        };

        "yuuto/calculator" = {
          panel_placement = "floating";
          panel_position = "center";
        };

       "oldirtty/color_picker" = {
          picker_tool = "grim_slurp";
          main-colorspace = "hex";
          notify-on-copy = true;
        };

        "muhammadessam/umbriel-monitor-control" = {
          config_path = "~/.config/umbriel/monitors.toml";
        };

        "noctalia/screen_recorder" = {
          color_range = "full";
          frame_rate = 120;
          frame_rate_mode = "cfr";
          video_bitrate_mode = "vbr";
          video_codec = "hevc";
          video_quality = "ultra";
          replay_duration = 5;
          replay_enabled = true;
        };

        "alexander/screen-toolkit" = {
          record-audio-out = true;
          record-codec = "hevc";
          record-fps = 120;
        };

        "amaurisd97/screen-capture" = {
          audio_source = "default_output";
          frame_rate = 120;
          normalize_audio = false;
          quality = "ultra";
        };

        "h-jangra/region-recorder" = {
          audio_source = "default_output";
          frame_rate = 120;
          video_codec = "hevc";
        };
      };
    };
  };

  programs.luciole = {
    enable = true;
    settings = {
      browser = {
        view_mode = "grid";
        show_hidden = false;
        background_opacity = backgroundOpacity;
        terminal_command = "ghostty --gtk-single-instance=false --working-directory";
      };
    };
  };

  programs.umbriel = {
    enable = true;

    settings = {
      general = {
        autostart = [
          "noctalia"
          "gpu-screen-recorder -w screen -f 120 -a default_output -c mp4 -r 5 -o ~/Videos/Recordings"
        ];
        show_cheatsheet = false;
      };

      include.optional.files = [
        "~/.config/umbriel/noctalia.toml"
        "noctalia-shaders.toml"
        "~/.config/umbriel/outputs.toml"
        "~/.config/umbriel/monitors.toml"
      ];

      # output.HDMI-A-1 = {
      #   mode = "3840x2160@120";
      #   hdr = "on";
      # };

      layout = {
        gap = windowGap;
        mode = "stacking"; # "scrolling", "dwindle", "master", or "stacking"
        stacking =  {
          drop_zones = true;
        };
      };

      input = {
        keyboard = {
          layout = "us";
          numlock_toggle = true;
        };
        touchpad = {
          enabled = true;
          tap = true;
          natural_scroll = true;
        };
        mouse = {
          accel_profile = "flat";
          sensitivity = 0.0;
        };
        tablet = {
          enabled = true;
        };
      };

      appearance = {
        prefer_no_csd = true;
        border_width = 0;
        corner_radius = cornerRadius;
        drag_opacity = 0.9;
        blur = {
          enabled = true;
          optimized = false;
          passes = 3;
          radius = 16;
          noise = 0.05;
          brightness = 1;
          contrast = 1;
          saturation = 1.5;
        };
        shadow = {
          enabled = false;
        };
        title_bar = {
          mode = "off";
          # height = 28;
          title_align = "center";
          button_position = "left";
          buttons = [ "minimize" "maximize" "close" ];
          # button_size = 14;
        };
      };

      colors.title_bar = {
        # close = "#FF5F56FF";
        # minimize = "#FFBD2EFF";
        # maximize = "#27C93FFF";
      };

      window_rule = [
        # Placement
        {
          match.app_id = "^(pavucontrol|nm-connection-editor|blueman-manager)$";
          default_floating = true;
        }
        {
          match.title = "^Picture-in-Picture$";
          default_pinned = true;
        }
        {
          match.app_id = "^dev\\.noctalia\\.Noctalia$";
          default_floating = true;
          default_floating_size_px = { width = 1440; height = 900; };
        }
        {
          match.app_id = "^com.gabm.satty$";
          default_floating = true;
          default_fullscreen = true;
        }

        # Titlebars
        {
          match.is_floating = true;
          title_bar = "negotiated";
        }
        {
          match.layout = "stacking";
          title_bar = "negotiated";
        }
        {
          match.is_maximized_to_edges = true;
          title_bar = "off";
        }

        # Blur
        {
          blur = true;
          blur_popups = true;
          blur_ignore_alpha = blurCutoff;
        }

        # Custom Layout, 1896 1028 are centerpoints with bar etc
        # {
        #   match.app_id = "^firefox$";
        #   default_floating = true;
        #   default_floating_size = { width = 0.333; height = 0.333; };
        #   default_position = { anchor = "top_left"; x = 604; y = 668; };
        # }
      ];

      layer_rule = [
        {
          match.namespace = "^noctalia-(bar-[^\"]+|notification|dock|panel|attached-panel|osd)$";
          blur = true;
          blur_ignore_alpha = blurCutoff;
          blur_optimized = false;
          blur_popups = true;
        }
      ];

      scratchpad = [
        {
          name = "terminal";
          spawn_when_empty = "ghostty";
          hide_when_empty = true;
          proportional_size = true;
        }
      ];

      keybinds = {
        # Launcher
        "Mod" = "spawn noctalia msg panel-toggle launcher";

        # Term
        "Mod+Return" = "spawn ghostty";

        # Clipboard
        "Mod+V" = "spawn noctalia msg panel-toggle clipboard";

        # Luciole
        "Mod+N" = "spawn luciole";

        # Window Switcher
        "Alt+Tab" = "spawn noctalia msg window-switcher hold current";
        "Alt+Shift+Tab" = "spawn noctalia msg window-switcher"; # --prev (does reverse order)

        # Window Controls
        "Mod+Q" = {
          action = "window-close";
          repeat = false;
        };
        "Mod+F" = {
          action = "window-toggle-fullscreen";
          repeat = false;
        };
        "Mod+M" = {
          action = "window-toggle-maximize";
          repeat = false;
        };

        # Swap current window mode
        "Mod+grave" = {
          action = "window-toggle-floating";
          repeat = false;
        };

        # Scratchpad
        "Mod+Space" = "scratchpad-toggle terminal";
        "Mod+Shift+Space" = "window-toggle-scratchpad terminal";

        # Cycle through specific layout modes on the current workspace
        "Mod+G" = {
          action = "workspace-set-layout toggle scrolling dwindle master stacking";
          repeat = false;
        };

        # Or jump directly to a specific layout mode
        "Mod+Shift+U" = "workspace-set-layout scrolling";
        "Mod+Shift+I" = "workspace-set-layout dwindle";
        "Mod+Shift+O" = "workspace-set-layout master";
        "Mod+Shift+P" = "workspace-set-layout stacking";

        # Switch to workspace 1–9
        "Mod+1" = "workspace-switch 1";
        "Mod+2" = "workspace-switch 2";
        "Mod+3" = "workspace-switch 3";
        "Mod+4" = "workspace-switch 4";
        "Mod+5" = "workspace-switch 5";
        "Mod+6" = "workspace-switch 6";
        "Mod+7" = "workspace-switch 7";
        "Mod+8" = "workspace-switch 8";
        "Mod+9" = "workspace-switch 9";

        # Toggle back to the previously active workspace
        "Mod+Tab" = "workspace-focus-last";

        # Switch to previous / next workspace
        "Mod+Page_Up" = "workspace-previous";
        "Mod+Page_Down" = "workspace-next";

        # Optional: scroll wheel with cooldown (built-in default behavior)
        "Mod+WheelUp" = { action = "workspace-previous"; cooldown_ms = 150; };
        "Mod+WheelDown" = { action = "workspace-next"; cooldown_ms = 150; };

        # Move focused window to previous / next workspace (and follow)
        "Mod+Shift+Page_Up" = "window-move-to-workspace-previous";
        "Mod+Shift+Page_Down" = "window-move-to-workspace-next";

        # Move focused window to previous / next workspace (without switching your view)
        "Mod+Ctrl+Shift+Page_Up" = "window-move-to-workspace-silent-previous";
        "Mod+Ctrl+Shift+Page_Down" = "window-move-to-workspace-silent-next";

        # Move focused window to workspace 1–9 (and follow)
        "Mod+Shift+1" = "window-move-to-workspace 1";
        "Mod+Shift+2" = "window-move-to-workspace 2";
        "Mod+Shift+3" = "window-move-to-workspace 3";
        "Mod+Shift+4" = "window-move-to-workspace 4";
        "Mod+Shift+5" = "window-move-to-workspace 5";
        "Mod+Shift+6" = "window-move-to-workspace 6";
        "Mod+Shift+7" = "window-move-to-workspace 7";
        "Mod+Shift+8" = "window-move-to-workspace 8";
        "Mod+Shift+9" = "window-move-to-workspace 9";

        # Move focused window over a pixel
        "Mod+Alt+Left"  = "window-move-by -1 0";
        "Mod+Alt+Right" = "window-move-by 1 0";
        "Mod+Alt+Up"    = "window-move-by 0 -1";
        "Mod+Alt+Down"  = "window-move-by 0 1";

        # Move focused window over 10 pixelx
        "Mod+Shift+Alt+Left"  = "window-move-by -10 0";
        "Mod+Shift+Alt+Right" = "window-move-by 10 0";
        "Mod+Shift+Alt+Up"    = "window-move-by 0 -10";
        "Mod+Shift+Alt+Down"  = "window-move-by 0 10";

        # # Resize from the bottom edge (grows/shrinks downward)
        # "Mod+Ctrl+Down" = "window-modify-height-down 1";
        # "Mod+Ctrl+Up"   = "window-modify-height-down -1";

        # # Or resize from the top edge (grows/shrinks upward)
        # "Mod+Ctrl+Shift+Up"   = "window-modify-height-up 1";
        # "Mod+Ctrl+Shift+Down" = "window-modify-height-up -1";

        # # Resize from the right edge (grows/shrinks rightward)
        # "Mod+Ctrl+Right" = "window-modify-width-right 1";
        # "Mod+Ctrl+Left"  = "window-modify-width-right -1";

        # # Or resize from the left edge (grows/shrinks leftward)
        # "Mod+Ctrl+Shift+Left"  = "window-modify-width-left 1";
        # "Mod+Ctrl+Shift+Right" = "window-modify-width-left -1";

        # Fullscreen capture -> open in Satty (crop/annotate inside Satty)
        "Print" = ''spawn sh -c 'grim -t ppm - | satty --filename - --fullscreen --output-filename "$HOME/Pictures/Screenshots/Linux/$(date +%Y-%m-%d_%H-%M-%S).png"' '';

        # Pre-selected region -> open in Satty
        "Shift+Print" = ''spawn sh -c 'grim -g "$(slurp)" -t ppm - | satty --filename - --output-filename "$HOME/Pictures/Screenshots/Linux/$(date +%Y-%m-%d_%H-%M-%S).png"' '';

        # Fullscreen capture -> open in Satty (clipboard-focused, Enter copies & exits)
        "Ctrl+Shift+Print" = ''spawn sh -c 'grim -t ppm - | satty --filename - --fullscreen --early-exit --copy-command wl-copy' '';
      
        # Save the current replay buffer (sends SIGUSR1)
        "Mod+F10" = {
          action = "spawn pkill -SIGUSR1 -f gpu-screen-recorder";
          repeat = false;
        };

        # Toggle regular screen recording on/off (starts if stopped, stops cleanly with SIGINT if running)
        "Mod+F9" = {
          action = ''spawn sh -c 'pkill -SIGINT -f gpu-screen-recorder || gpu-screen-recorder -w screen -f 120 -a default_output -c mp4 -o "$HOME/Videos/Recordings/$(date +%Y-%m-%d_%H-%M-%S).mp4"' '';
          repeat = false;
        };

        # Optional: Open the ShadowPlay-style overlay UI (if gpu-screen-recorder-ui is installed)
        "Mod+Z" = {
          action = "spawn gsr-ui";
          repeat = false;
        };
      };
    };
  };

  home.stateVersion = "26.11";
}
