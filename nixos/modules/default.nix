# Module layer for volnixos hosts. Each file owns one concern; host instances
# (../hosts/<name>.nix) set options and machine values on top.
{
  imports = [
    ./anonymous-mode
    ./ai-stack.nix
    ./iphone-control.nix
    ./audio.nix
    ./backup.nix
    ./boot.nix
    ./captive-portal.nix
    ./containers.nix
    ./devcoredump.nix
    ./desktop.nix
    ./monitoring.nix
    ./networking.nix
    ./nix-settings.nix
    ./packages.nix
    ./persist-luks.nix
    ./programs.nix
    ./secrets.nix
    ./services.nix
    ./systemd.nix
    ./travel-bubble.nix
    ./users.nix
  ];
}
