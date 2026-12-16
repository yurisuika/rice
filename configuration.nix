{ config, lib, inputs, pkgs, ... }:

let
  systemFont = "GeistMono NF";

  gdmMonitors = pkgs.writeText "gdm-monitors.xml"
    (builtins.readFile /home/yuri/.config/monitors.xml);

  cmvnd-fonts = pkgs.runCommand "cmvnd-fonts" {
    src = pkgs.fetchFromGitHub {
      owner = "cmvnd";
      repo = "fonts";
      rev = "master";
      sha256 = "sha256-bfMRd30rpjhu5UGFoWwKjx1clWSAjoYpBZOSdSMEldU="; 
    };
  } ''
    mkdir -p $out/share/fonts/misc
    cp $src/*.otb $out/share/fonts/misc/
    cp $src/*.bdf $out/share/fonts/misc/
    cp $src/spectrum-fonts/*.otb $out/share/fonts/misc/ 2>/dev/null || true
    cp $src/spectrum-fonts/*.bdf $out/share/fonts/misc/ 2>/dev/null || true
  '';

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

  hardware = {
    enableRedistributableFirmware = true;
    graphics = {
      enable = true;
      enable32Bit = true;
    };
    amdgpu.opencl.enable = true;
    opentabletdriver = {
      enable = true;
      daemon.enable = true;
    };
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
    i2c.enable = true;
    wooting.enable = true;
  };

  home-manager = {
    useUserPackages = true;
    users.yuri = {};
  };

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    trusted-users = [ "@wheel" ];
    warn-dirty = false;
  };

  networking = {
    hostName = "oppai";
    wireless.enable = true;
    networkmanager.enable = true;
  };

  time.timeZone = "America/Los_Angeles";

  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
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
  };

  users.users."yuri" = {
    isNormalUser = true;
    description = "yuri";
    shell = pkgs.fish; # zsh fish
    extraGroups = [ "networkmanager" "wheel" "mpd" "video" "render" "transmission" ];
  };

  security = {
    sudo = {
      enable = true;
      wheelNeedsPassword = false;
    };
    pam.services.greetd.enableGnomeKeyring = true;
    rtkit.enable = true;
    polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (subject.isInGroup("wheel")) {
          return polkit.Result.YES;
        }
      });
    '';
  };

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
        font_family = systemFont;
        corner_radius_scale = 1.0;
        hide_logo = true;

        wallpaper = {
          path = "/home/yuri/Pictures/Waifus/_mascot/wall/debu.png";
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

  services.desktopManager.gnome.enable = true;

  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
    systemd.enable = true;
  };

  programs.umbriel = {
    enable = true;
    portalPackage = null;
  };

  programs.nix-ld = {
    enable = true;
    libraries = with pkgs; [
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
      wootility
      wooting-udev-rules
    ];
  };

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
    # gamescopeSession.enable = true;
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

  programs.gpu-screen-recorder = {
    enable = true;
    ui.enable = false;
  };

  services.jellyfin = {
    enable = true;
    openFirewall = true;
    user = "yuri";
    group = "users";
    dataDir = "/home/yuri/.local/share/jellyfin";
    cacheDir = "/home/yuri/.cache/jellyfin";
    # dataDir = "/run/media/yuri/Data/jellyfin";
    # cacheDir = "/run/media/yuri/Data/jellyfin/cache";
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
    home = "/home/yuri";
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
    enable = false;
    port = 8045;
    # configFile = "/etc/sillytavern/config.yaml";
  };

  systemd.user.services.sillytavern = {
    description = "SillyTavern User Service";
    after = [ "network.target" ];
    wantedBy = [ "default.target" ];
    path = [ pkgs.gitMinimal ];

    serviceConfig = {
      Type = "simple";
      ExecStart = "${pkgs.lib.getExe pkgs.sillytavern} --port 8045";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  services.caddy = {
    enable = true;

    virtualHosts."jelly.yurisuika.dev".extraConfig = ''
      reverse_proxy localhost:8096
    '';

    # virtualHosts."matrix.yurisuika.dev".extraConfig = ''
    #   reverse_proxy localhost:8008
    # '';

    # virtualHosts."yurisuika.dev".extraConfig = ''
    #   reverse_proxy localhost:8008
    # '';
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
    hai = "fastfetch";
    oppai = "sudo nixos-rebuild switch --impure --flake ~/.nixos";
    sugoi = "oppai --upgrade";
    astro = "astroterm -u -c --fps=120 --city=\"San Diego\"";
  };

  fonts = {
    packages = with pkgs; [
      nerd-fonts.fira-code
      nerd-fonts.jetbrains-mono
      nerd-fonts.geist-mono
      nerd-fonts.recursive-mono
      noto-fonts
      noto-fonts-monochrome-emoji
      noto-fonts-color-emoji
      cmvnd-fonts
    ];

    fontconfig = {
      enable = true;
      allowBitmaps = true; 
      defaultFonts = {
        monospace = [ systemFont "GeiestMono NF" ];
        sansSerif = [ systemFont "GeistMono NF" ];
        serif = [ systemFont "GeistMono NF" ];
        emoji = [ "Noto Emoji" ];
      };
      localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <match target="font">
            <test name="outline" compare="eq">
              <bool>false</bool>
            </test>
            <edit name="pixelsizefixupfactor" mode="assign">
              <double>1.0</double>
            </edit>
          </match>
        </fontconfig>
      '';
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

  networking.firewall.allowedTCPPorts = [ 80 443 ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # networking.firewall.enable = false;

  system.stateVersion = "26.11";
}
