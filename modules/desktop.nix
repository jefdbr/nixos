{
  config,
  pkgs,
  inputs,
  user,
  ...
}:
let
  flakeDir = config.programs.nh.flake;

  umbriel-fms = pkgs.writeShellApplication {
    name = "umbriel-fms";
    runtimeInputs = [ pkgs.jq ];
    text = ''
      last=""
      umbriel subscribe workspaces | while IFS= read -r line; do
        layout=$(printf '%s\n' "$line" | jq -r '
          .data | (if type=="array" then . else (.workspaces // []) end)
          | map(select(.focused)) | .[0].layout // empty' || true)

        if [ -z "$layout" ]; then continue; fi

        if [ "$layout" = stacking ]; then want=off; else want=always; fi
        if [ "$want" = "$last" ]; then continue; fi

        if umbriel config set input.focus.follows_mouse "\"$want\""; then
          last=$want
        fi
      done
    '';
  };
in
{
  imports = [
    inputs.noctalia-greeter.nixosModules.default
    inputs.umbriel.nixosModules.default
  ];

  environment.systemPackages = with pkgs; [
    xwayland-satellite
    nautilus
  ];

  hardware.opentabletdriver.enable = true;

  services = {
    keyd = {
      enable = true;
      keyboards.default = {
        ids = [ "*" ];
        settings = {
          main = {
            capslock = "overload(nav, capslock)";
          };
          nav = {
            h = "left";
            j = "down";
            k = "up";
            l = "right";
          };
        };
      };
    };

    displayManager.noctalia-greeter = {
      enable = true;
      passwordless-sync-users = [ user ];
      settings = {
        user.default = user;
        appearance = {
          scheme_selector_position = "hidden";
          hide_logo = true;
        };
        cursor = {
          path = pkgs.bibata-cursors;
          theme = "Bibata-Modern-Ice";
          size = 24;
        };
      };
    };

    printing.enable = true;
    avahi = {
      enable = true;
      nssmdns4 = true;
      openFirewall = true;
    };
    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      extraConfig.pipewire."99-disable-x11-bell" = {
        "context.properties" = {
          "module.x11.bell" = false;
        };
      };
      wireplumber = {
        enable = true;
        extraConfig."90-prevent-helium-mic-adjust" = {
          "access.rules" = [
            {
              matches = [ { "application.process.binary" = "helium"; } ];
              actions = {
                update-props = {
                  "default_permissions" = "rx";
                };
              };
            }
          ];
        };
      };
    };
  };

  xdg.portal = {
    enable = true;
    extraPortals = [
      inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
      pkgs.xdg-desktop-portal-gtk
    ];
    config.common = {
      default = [ "gtk" ];
      "org.freedesktop.impl.portal.FileChooser" = [
        "luciole"
        "gtk"
      ];
    };
  };

  programs = {
    dconf.enable = true;
    kdeconnect.enable = true;
    umbriel.enable = true;
    gpu-screen-recorder.enable = true;
  };

  home-manager.users.${user} =
    { config, ... }:
    {
      imports = [
        inputs.nix-index-database.homeModules.nix-index
        inputs.luciole.homeModules.default
      ];

      xdg.configFile."umbriel/config.toml".source =
        config.lib.file.mkOutOfStoreSymlink "${flakeDir}/assets/umbriel.toml";

      programs = {
        kitty = {
          enable = true;
          settings = {
            enable_audio_bell = false;
            window_padding_width = 5;
            hide_window_decorations = true;
            confirm_os_window_close = 0;
            shell = "zsh";
            scrollback_lines = 10000;
          };
        };
        rbw = {
          enable = true;
          settings = {
            email = "jeffreydebaere19@gmail.com";
            base_url = "https://home-server.tailf8334c.ts.net:1052/";
            pinentry = pkgs.pinentry-gnome3;
            lock_timeout = 3600;
          };
        };
        vscode.enable = true;
        fzf.enable = true;
        nix-index-database.comma.enable = true;
        luciole = {
          enable = true;
          settings = {
            browser = {
              view_mode = "grid";
              show_hidden = false;
            };
          };
        };
      };

      systemd.user.startServices = "sd-switch";

      home.packages = with pkgs; [
        inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
        umbriel-fms
        swappy
        mpv
        wl-clipboard
        wl-mirror
        wtype
        spotify
        libnotify
        krita
        xournalpp
        rnote
      ];
    };
}
