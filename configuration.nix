{ config, lib, inputs, pkgs, ... }:

let
  gdmMonitors = pkgs.writeText "gdm-monitors.xml"
    (builtins.readFile /home/yuri/.config/monitors.xml);

in
{
  imports = [
    /etc/nixos/hardware-configuration.nix
    inputs.umbriel.nixosModules.default
  ];

  nixpkgs.overlays = [ inputs.millennium.overlays.default ];

  boot = {
    plymouth = {
      enable = true;
      theme = "lone";
      themePackages = with pkgs; [ (adi1090x-plymouth-themes.override { selected_themes = [ "lone" ]; }) ];
    };

    loader = {
      timeout = 0;
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    consoleLogLevel = 0;
    kernelPackages = pkgs.linuxPackages_testing;
    kernelParams = [
      "amdgpu.dc_feature_mask=0x400"
      "quiet"
      "splash"
      "boot.shell_on_fail"
      "loglevel=3"
      "rd.udev.log_level=3"
      "udev.log_priority=3"
      "rd.systemd.show_status=auto"
    ];

    supportedFilesystems = [ "ntfs" ];

    initrd.kernelModules = [ "amdgpu" ];
  };

  systemd.tmpfiles.rules = [
    "L+ /var/lib/gdm/seat0/config/monitors.xml - - - - ${gdmMonitors}"
  ];

  hardware.enableRedistributableFirmware = true;
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };
  hardware.i2c.enable = true;

  home-manager.useUserPackages = true;
  home-manager.users.yuri = {
  };

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "@wheel" ];
    warn-dirty = false;
  };

  networking.hostName = "oppai";
  networking.wireless.enable = true;
  networking.networkmanager.enable = true;

  time.timeZone = "America/Los_Angeles";

  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  users.users."yuri" = {
    isNormalUser = true;
    description = "yuri";
    shell = pkgs.fish; # zsh fish
    extraGroups = [ "networkmanager" "wheel" "mpd" "video" "render" "transmission" ];
  };

  security.sudo = {
    enable = true;
    wheelNeedsPassword = false;
  };
  security.pam.services.greetd.enableGnomeKeyring = true;

  services.libinput.enable = true;
  services.gnome.gnome-keyring.enable = true;
  services.blueman.enable = true;

  services.mpd = {
    enable = false;
    user = "yuri";
    dataDir = "/var/lib/mpd";
    settings = {
      music_directory = "/home/yuri/Music";
      # music_directory = "/run/media/yuri/Media/Music";
      # playlist_directory = "/home/yuri/.config/mpd/playlists";
      # db_file = "${dataDir}/tag_cache";
      bind_to_address = "127.0.0.1";
      audio_output = [
        {
          type = "pipewire";
          name = "PipeWire";
        }
      ];
    };
    # openFirewall = true;
    # startWhenNeeded = true;
  };

  services.xserver = {
    enable = true;
    wacom = {
      enable = true;
    };
    xkb = {
      layout = "us";
      variant = "";
    };
  };

  services.udisks2.enable = true;
  services.gvfs.enable = true;
  services.devmon.enable = false;
  services.getty.autologinUser = "yuri";
  services.openssh.enable = true;
  services.fstrim.enable = true;
  services.printing.enable = true;
  services.hardware.openrgb.enable = true;

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    wireplumber.enable = true;
    # systemWide = true;
    # jack.enable = true;
  };

  services.displayManager.noctalia-greeter = {
    enable = true;
    passwordlessSyncUsers = [ "yuri" ];
    settings = {
      cursor.size = 24;
      keyboard.layout = "us";
      appearance = {
        scheme = "Synced";
        theme_mode = "dark";
        font_family = "monospace";
        corner_radius_scale = 1.0;
        hide_logo = true;

        wallpaper = {
          path = "/home/yuri/Pictures/Waifus/Aiura/__uehara_ayuko_iwasawa_saki_and_amaya_kanaka_aiura_drawn_by_yuuki_tatsuya__3573d053d2788ee5eb64ff493b5c667f.png"; # Must be readable by the greetd user
          fill_mode = "crop"; # center, crop, fit, stretch, repeat, or span
          blur = 0.5;
          tint = 0.2;
        };
      };
    };
    cursorTheme = {
      package = pkgs.vanilla-dmz;
      name = "Vanilla DMZ";
    };
  };

  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
    systemd.enable = true;
  };

  programs.umbriel = {
    enable = true;
    portalPackage = null;
  };

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    # Required for something that I've forgotten what
    zlib
    stdenv.cc.cc.lib

    # Required for datagen in IDEA
    libglvnd
    mesa
    glfw3-minecraft
    wayland
    libxkbcommon
    libX11
    libXext
    libXcursor
    libXrandr
    libXi
    libXxf86vm
    udev
  ];

  programs.firefox.enable = true;
  programs.zsh.enable = true;
  programs.fish.enable = true;

  services.flatpak.enable = true;

  programs.appimage = {
    enable = true;
    binfmt = true;
  };

  programs.steam = {
    enable = true;
    remotePlay.openFirewall = true;
    dedicatedServer.openFirewall = true;
    package = pkgs.millennium-steam;
    gamescopeSession.enable = true;
  };

  programs.gamescope = {
    enable = true;
    capSysNice = true;
  };

  programs.tmux = {
    enable = true;
    clock24 = true;
    extraConfig = ''
      set -g mouse on
      set -g base-index 1
    '';
  };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
    user = "yuri";
    group = "users";
    # dataDir = "/run/media/yuri/Data/Jellyfin/Data";
    # cacheDir = "/run/media/yuri/Software/Jellyfin/Data/cache";
  };

  systemd.services.transmission.serviceConfig = {
    BindPaths = [
      "/home/yuri"
      "/run/media/yuri"
    ];
  };

  services.transmission = {
    enable = true;
    package = pkgs.transmission_4;
    openPeerPorts = true;
    openRPCPort = true;
    user = "yuri";
    group = "users";
    settings = {
      download-dir = "/home/yuri/Torrents";
      incomplete-dir-enabled = true;
      incomplete-dir = "/home/yuri/Torrents/.incomplete";
      watch-dir = "/home/yuri/Torrents/.torrent";
      watch-dir-enabled = true;
      umask = 2;
    };
  };

  services.llama-cpp = {
    enable = true;
    package = pkgs.llama-cpp-vulkan;  

    settings = {
      hf-repo = "rakshazi/Dark-Scarlett-v1.0-26B-A4B-Uncensored-GGUF:Q4_K_M";
      offline = false;
      host = "127.0.0.1";
      port = 8081;
      ctx-size = 65536;
      n-gpu-layers = 99;
    };

    openFirewall = false;
  };

  environment.variables = {
    HF_HOME = "/run/media/yuri/Data/AI/huggingface";
    HF_HUB_CACHE = "/run/media/yuri/Data/AI/huggingface/hub";
    LLAMA_CACHE = "/run/media/yuri/Data/AI/huggingface/hub";
#    XDG_RUNTIME_DIR = "/run/llama-cpp";
#    XDG_CACHE_HOME = "/var/cache/llama-cpp";
#    MESA_SHADER_CACHE_DIR = "/var/cache/llama-cpp";
  };

  systemd.services.llama-cpp = {
    serviceConfig = {
      CacheDirectory = "llama-cpp";
      BindReadOnlyPaths = [
        "/run/media/yuri/Data/AI/huggingface"
      ];
    };
  };

  systemd.user.services.llama-server = {
    description = "llama-server background service";
    wantedBy = [ "default.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.llama-cpp-vulkan}/bin/llama-server --host 127.0.0.1 --port 9931 -c 65536";
      Restart = "on-failure";
    };
  };

  services.sillytavern = {
    enable = true;
    port = 8045;
  };

  nixpkgs.config = { # Required for Intellij IDEA
    allowUnfree = true;
    packageOverrides = pkgs: {
      unstable = import <nixos-unstable> {
        config = config.nixpkgs.config;
      };
    };
  };

  environment.systemPackages = with pkgs; [
    curl
    eza
    fd
    ffmpeg
    git
    gparted
    jq
    ntfs3g
    ripgrep
    tree
    tuigreet
    udiskie
    wget
  ];

  environment.sessionVariables.NIXOS_OZONE_WL = "1"; # Force Wayland instead of XWayland

  environment.shellAliases = {
    oppai = "sudo nixos-rebuild switch --impure --flake ~/.nixos";
    astro = "astroterm -u -c --fps=120 --city=\"San Diego\"";
  };

  fonts = {
    packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
      noto-fonts
      noto-fonts-color-emoji
    ];

    fontconfig = {
      enable = true;
      defaultFonts = {
        monospace = [ "JetBrainsMono NF" ];
        sansSerif = [ "JetBrainsMono NF" ];
        serif = [ "JetBrainsMono NF" ];
        emoji = [ "Noto Color Emoji" ];
      };
    };
  };

  xdg.portal = {
    enable = true;
    xdgOpenUsePortal = true;
    extraPortals = [
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      pkgs.xdg-desktop-portal-umbriel
      pkgs.xdg-desktop-portal-gtk
    ];
    config.umbriel = {
      default = [ "umbriel" "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "luciole" "gtk" ];
    };
  };

  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # networking.firewall.enable = false;

  system.stateVersion = "26.11";
}
