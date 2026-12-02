{ config, pkgs, ... }:

# Claude Code, pinned to the official native binary instead of nixpkgs
# (nixpkgs lags behind and the API rejects old client versions).
#
# To bump: get the new version and checksum, then edit `version` and `sha256`:
#   curl -fsSL https://downloads.claude.ai/claude-code-releases/latest
#   curl -fsSL https://downloads.claude.ai/claude-code-releases/<version>/manifest.json \
#     | jq -r '.platforms["darwin-arm64"].checksum'
# then run: nix-switch xccelerated
let
  version = "2.1.334";

  binary = pkgs.fetchurl {
    url = "https://downloads.claude.ai/claude-code-releases/${version}/darwin-arm64/claude";
    # sha256 from the release manifest.json (platforms.darwin-arm64.checksum)
    sha256 = "sha256:99400f510692e6ff7ce1a5b816c2e88ad5ac8f67e4aac6dfca57d3ac6f6a127d";
  };

  claude-code = pkgs.stdenv.mkDerivation {
    pname = "claude-code";
    inherit version;

    src = binary;
    dontUnpack = true;

    # Self-contained signed executable: stripping or patching would corrupt it.
    dontStrip = true;
    dontFixup = true;

    installPhase = ''
      mkdir -p $out/bin
      cp $src $out/bin/claude
      chmod +x $out/bin/claude
    '';

    meta.mainProgram = "claude";
  };
in
{
  home.packages = [ claude-code ];

  # The store is read-only, so the built-in updater can't replace the binary.
  # Updates happen by bumping `version` above.
  home.sessionVariables.DISABLE_AUTOUPDATER = "1";
}
