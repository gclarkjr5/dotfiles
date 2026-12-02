{
  config,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    # fedex only modules here
    ../programs/copilot.nix
    ../programs/codex.nix
    ../programs/jira.nix
    ../programs/corporate-ca.nix
    ../programs/sshfs.nix
  ];

  programs.corporateCa = {
    enable = true;
    bundlePath = "${config.home.homeDirectory}/.local/share/certs/fedex-ca-bundle.pem";
    certificateNames = [
      "FedEx Corporation Root CA"
      "FedEx Corporation Issuing CA"
      "FedExAVXRootCA"
      "FedExAVXIntermediateCA"
    ];
  };

  programs.nushellProfile.configDir = ../config/fedex/nushell;
  programs.gitProfile.hostname = "MAC-K03793KGLV";

  # home.activation.fedexPostSwitch = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
  #   if command -v kubectl >/dev/null 2>&1; then
  #     kubectl config unset current-context >/dev/null 2>&1 || true
  #   fi

  #   if command -v gcloud >/dev/null 2>&1; then
  #     gcloud auth login
  #   fi

  #   if command -v az >/dev/null 2>&1; then
  #     az login
  #   fi
  # '';

  home.activation.fedexProfileName = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    mkdir -p "$HOME/.config/hm-profile"
    printf '%s\n' 'fedex' > "$HOME/.config/hm-profile/name"
  '';

  home.file =
    lib.mkIf (builtins.pathExists "${config.programs.nushellProfile.configDir}/.gcloud_encryption.nu")
      {
        ".custom_nu/.gcloud_encryption.nu".source =
          "${config.programs.nushellProfile.configDir}/.gcloud_encryption.nu";
        ".custom_nu/.azure_sas.nu".source = "${config.programs.nushellProfile.configDir}/.azure_sas.nu";
      };
}
