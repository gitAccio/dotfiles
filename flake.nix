{
  description = "NixOS + Mango + vibepanel con pannelli separati";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    mango = {
      url = "github:mangowm/mango";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vibepanel.url = "github:prankstr/vibepanel/v0.18.0";
  };

  outputs = { nixpkgs, home-manager, mango, vibepanel, ... }:
    let
      system = "x86_64-linux";
      # vibepanel con la tua patch
      panel = vibepanel.packages.${system}.default.overrideAttrs (old: {
        patches = (old.patches or [ ]) ++ [ ./patches/vibepanel-panels.patch ];
        doCheck = false;
      });

      # ===== PROGRAMMI E CONFIGURAZIONI UTENTE =====
      home = { pkgs, lib, ... }:
        let
          # i percorsi di Arch non esistono su NixOS
          mangoDir = pkgs.runCommand "mango-config" { } ''
            cp -r ${./config/mango} $out
            chmod -R u+w $out
            sed -i 's|/usr/lib/xfce-polkit/xfce-polkit|${pkgs.polkit_gnome}/libexec/polkit-gnome-authentication-agent-1|' \
              $out/custom/autostart.conf
          '';
          link = name: lib.nameValuePair name { source = ./config + "/${name}"; };
          present = builtins.filter (n: builtins.pathExists (./config + "/${n}"))
            [ "vibepanel" "swayidle" "hypr" "fuzzel" "flameshot" "mangobar" ];
        in
        {
          home.stateVersion = "26.11";

          xdg.configFile = builtins.listToAttrs (map link present) // {
            mango.source = mangoDir;
          };

          home.file.".local/bin/vibepanel".source = "${panel}/bin/vibepanel";
          home.file.".local/bin/shot-window" = {
            source = ./bin/shot-window;
            executable = true;
          };

          home.packages = [ panel ] ++ (with pkgs; [
            fuzzel hyprpicker grim slurp flameshot jq wl-clipboard cliphist nwg-clipman
            waypaper swaybg swayidle brightnessctl libnotify qimgv
          ]);
        };

      # ===== SISTEMA =====
      systemConfig = { pkgs, ... }:
        {
          nix.settings.experimental-features = [ "nix-command" "flakes" ];
          nixpkgs.config.allowUnfree = true;

          boot.loader.systemd-boot.enable = true;   # UEFI: nella VM scegli OVMF
          boot.loader.efi.canTouchEfiVariables = true;

          networking.hostName = "nixos";
          networking.networkmanager.enable = true;
          time.timeZone = "Europe/Rome";
          i18n.defaultLocale = "it_IT.UTF-8";
          console.keyMap = "it";

          users.users.accio = {
            isNormalUser = true;
            extraGroups = [ "wheel" "networkmanager" "video" ];
            initialPassword = "cambiami";   # poi: passwd
          };

          programs.mango.enable = true;
          programs.hyprlock.enable = true;   # configura anche PAM

          services.greetd = {
            enable = true;
            settings.default_session = {
              command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd mango";
              user = "greeter";
            };
          };

          security.polkit.enable = true;
          security.rtkit.enable = true;
          services.pipewire = {
            enable = true;
            alsa.enable = true;
            pulse.enable = true;
          };
          hardware.graphics.enable = true;
          hardware.bluetooth.enable = true;
          services.upower.enable = true;

          # utili solo in VM
          services.qemuGuest.enable = true;
          services.spice-vdagentd.enable = true;

          fonts.packages = [ pkgs.nerd-fonts.shure-tech-mono ];
          environment.systemPackages = with pkgs; [ git foot ];

          system.stateVersion = "26.11";
        };
    in {
      nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
        inherit system;
        modules = [
          /etc/nixos/hardware-configuration.nix   # generato dall'installer
          systemConfig
          mango.nixosModules.mango
          home-manager.nixosModules.home-manager
          {
            home-manager.useGlobalPkgs = true;
            home-manager.useUserPackages = true;
            home-manager.users.accio = home;
          }
        ];
      };
    };
}
