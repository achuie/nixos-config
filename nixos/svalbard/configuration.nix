# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ inputs, outputs, config, lib, pkgs, ... }:

{
  imports =
    [
      # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  boot.loader.grub = {
    enable = true;
    device = "nodev";
    efiSupport = true;
    efiInstallAsRemovable = true;
    enableCryptodisk = true;
    configurationLimit = 20;
  };
  # boot.loader.grub.efiSupport = true;
  # boot.loader.grub.efiInstallAsRemovable = true;
  boot.loader.efi.efiSysMountPoint = "/boot/efi";
  boot.loader.efi.canTouchEfiVariables = false;
  boot.initrd = {
    luks.devices.root = {
      device = "/dev/disk/by-uuid/c2eaa586-d09d-4d28-a582-1ae15c1ee236";
      preLVM = true;
      keyFile = "/keyfile0.bin";
      allowDiscards = true;
    };
    secrets = {
      "keyfile0.bin" = "/etc/secrets/initrd/keyfile0.bin";
    };
  };
  boot.initrd.kernelModules = [ "zfs" ];
  boot.supportedFilesystems = [ "zfs" ];
  boot.kernelPackages = config.boot.zfs.package.latestCompatibleLinuxPackages;
  boot.zfs.allowHibernation = false;
  boot.zfs.devNodes = "/dev/disk/by-id";

  networking.hostName = "svalbard";
  networking.hostId = "1467377d";
  networking.networkmanager.enable = true; # Easiest to use and most distros use this by default.

  time.timeZone = "Asia/Tokyo";

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  # Enable the X11 windowing system.
  # services.xserver.enable = true;


  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  services.fstrim.enable = true;
  services.zfs = {
    autoScrub.enable = true;
    trim.enable = true;
  };

  services.pipewire = {
    enable = true;
    audio.enable = true;
    alsa = { enable = true; support32Bit = true; };
    pulse.enable = true;
    wireplumber.enable = true;
    socketActivation = true;
  };
  # hardware.pulseaudio.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  users.users = {
    achuie = {
      isNormalUser = true;
      extraGroups = [ "wheel" "networkmanager" "syncthing" ];
      shell = pkgs.zsh;
    };

    jilaada = {
      isNormalUser = true;
      extraGroups = [ "networkmanager" ];
      shell = pkgs.zsh;
    };

    bard = {
      isNormalUser = true;
      extraGroups = [ "networkmanager" ];
      shell = pkgs.zsh;
    };

    llama = {
      isSystemUser = true;
      group = "llama";
      extraGroups = [ "render" "video" ];
    };

    jellyfin.extraGroups = [ "render" "video" ];
  };
  users.groups.llama = { };

  programs = {
    zsh.enable = true;
    firefox = {
      enable = true;
      policies.OfferToSaveLogins = false;
      # policies = {
      #   OfferToSaveLogins = false;
      #   Preferences = {
      #     # Temporary workaround for local red-tinted video playback.
      #     # Keep GPU page compositing and Jellyfin hardware transcoding enabled.
      #     # TODO: Retest playback and remove if this does not fix the tint,
      #     # or once Firefox/Mesa hardware video decoding works correctly.
      #     "media.hardware-video-decoding.enabled" = {
      #       Value = false;
      #       Status = "locked";
      #     };
      #   };
      # };
    };
  };

  nix = {
    registry = lib.mapAttrs (_: value: { flake = value; }) inputs;
    nixPath = lib.mapAttrsToList (key: value: "${key}=${value.to.path}") config.nix.registry;
    settings = {
      experimental-features = [ "nix-command" "flakes" ];
      auto-optimise-store = true;
    };
  };

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment = {
    systemPackages = with pkgs; [
      vim
      git
      lynx
      fd
      ripgrep
      rsync
      pciutils
      smartmontools
      libva-utils
      vulkan-tools
      radeontop
      btop
      killall
      inputs.achuie-nvim.packages.${pkgs.system}.nvim

      noto-fonts
      noto-fonts-cjk-serif
      noto-fonts-cjk-sans
      noto-fonts-color-emoji

      jellyfin
      jellyfin-web
      jellyfin-ffmpeg
      jellyfin-tui
    ];
    pathsToLink = [ "/libexec" ];
  };

  services.desktopManager.plasma6.enable = true;

  security = {
    rtkit.enable = true;
    polkit = {
      enable = true;
      # extraConfig = ''
      #   polkit.addRule(function (action, subject) {
      #     if (
      #       subject.isInGroup("users") &&
      #       [
      #         "org.freedesktop.login1.reboot",
      #         "org.freedesktop.login1.reboot-multiple-sessions",
      #         "org.freedesktop.login1.power-off",
      #         "org.freedesktop.login1.power-off-multiple-sessions",
      #       ].indexOf(action.id) !== -1
      #     ) {
      #       return polkit.Result.YES;
      #     }
      #   });
      # '';
    };
    pam.services.hyprlock = { };
  };

  # Don’t shutdown when power button is short-pressed
  services.logind.settings.Login = {
    handlePowerKey = "ignore";
    handlePowerKeyLongPress = "poweroff";
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  services.tailscale = {
    enable = true;
    openFirewall = true;
    authKeyFile = config.age.secrets.svalbard_tailscale_key.path;
    # --ssh is broken https://github.com/juanfont/headscale/issues/2674
    extraUpFlags = [
      "--login-server=https://isthmus.huie.dev"
      "--advertise-tags=tag:server"
    ];
  };

  # Mesa provides RadeonSI VA-API and RADV Vulkan for the RX 580.
  hardware.graphics.enable = true;

  services.jellyfin = {
    enable = true;
    openFirewall = false;

    hardwareAcceleration = {
      enable = true;
      type = "vaapi";
      # Identify it with ls -l /dev/dri/by-path/ and verify using:
      # sudo -u jellyfin vainfo --display drm --device /dev/dri/renderD128
      device = "/dev/dri/renderD128";
    };

    # Back up and replace encoding.xml on service start. Dashboard encoding
    # changes will be overwritten; Nix is the source of truth for these settings.
    forceEncodingConfig = true;

    transcoding = {
      enableHardwareEncoding = true;
      enableToneMapping = true;

      hardwareDecodingCodecs = {
        h264 = true;
        hevc = true;
        hevc10bit = true;
        mpeg2 = true;
        vc1 = true;
        vp8 = false;
        vp9 = false;
        av1 = false;
        hevcRExt10bit = false;
        hevcRExt12bit = false;
      };

      hardwareEncodingCodecs = {
        hevc = true; # RX 580 supports 8-bit HEVC encoding, not Main10 encoding.
        av1 = false;
      };

      enableIntelLowPowerEncoding = false;
      enableSubtitleExtraction = true;
      threadCount = null; # Automatic.
      throttleTranscoding = false; # Enable after playback is verified stable.
    };
  };

  services.caddy = {
    enable = true;
    virtualHosts = {
      "http://jellyfin.svalbard.tn.home.arpa" = {
        extraConfig = ''
          reverse_proxy 127.0.0.1:8096
          '';
      };
      "http://llm.svalbard.tn.home.arpa" = {
        extraConfig = ''
          reverse_proxy 127.0.0.1:8080
          '';
      };
    };
  };

  systemd.tmpfiles.rules = [
    # Syncthing needs access to user's home
    "d /home/achuie 0750 achuie syncthing"
    "d /home/achuie/Sync 2770 achuie syncthing"
    # Create directories required for llama-server
    "d /var/lib/llama 0750 llama llama -"
    "d /var/lib/llama/models 0750 llama llama -"
  ];

  services.syncthing = {
    enable = true;
    openDefaultPorts = true;
    guiAddress = "0.0.0.0:8384";
  };
  users.users.syncthing.extraGroups = [ "users" ];
  # Ensure group read/write permissions
  systemd.services.syncthing.serviceConfig.UMask = "5007";
  systemd.services.fix-syncthing-perms = {
    serviceConfig = { Type = "oneshot"; User = "root"; };
    script = ''
      find "/home/achuie/Sync" -type f \( ! -group syncthing -or ! -perm -g=rw \) -not -path "*/.st*" -exec chgrp syncthing {} \; -exec chmod g+rw {} \;
      find "/home/achuie/Sync" -type d \( ! -group syncthing -or ! -perm -g=rwxs \) -not -path "*/.st*" -exec chgrp syncthing {} \; -exec chmod g+rwxs {} \;
    '';
    path = [ ];
  };
  systemd.timers.fix-syncthing-perms = {
    wantedBy = [ "timers.target" ];
    partOf = [ "fix-syncthing-perms.service" ];
    timerConfig.OnCalendar = "*-*-* *:00:00";
  };

  systemd.services.llama-server =
    let
      llama-cpp-vulkan = pkgs.llama-cpp.override { vulkanSupport = true; };
    in
    {
      description = "llama.cpp OpenAI-compatible server";
      wantedBy = [ "multi-user.target" ];
      after = [ "network.target" ];
      unitConfig = {
        ConditionPathExists = [
          "/var/lib/llama/models/gemma4-current.gguf"
          "/var/lib/llama/models/gemma4-current-mmproj.gguf"
        ];
      };

      serviceConfig = {
        User = "llama";
        Group = "llama";
        Restart = "on-failure";
        RestartSec = "5s";
        WorkingDirectory = "/var/lib/llama";
        ExecStart = "${llama-cpp-vulkan}/bin/llama-server --host 127.0.0.1 --port 8080 --model /var/lib/llama/models/gemma4-current.gguf --mmproj /var/lib/llama/models/gemma4-current-mmproj.gguf --alias gemma4 --ctx-size 4096 --n-gpu-layers 10";
      };
    };

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    authorizedKeysInHomedir = true;
    allowSFTP = true;
    settings = { PasswordAuthentication = false; };
  };

  networking.firewall = {
    enable = true;
    interfaces.tailscale0.allowedTCPPorts = [ 80 ];
  };

  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "23.11"; # Did you read the comment?

}
