{ config, pkgs, ... }:

let
  tarball = pkgs.fetchurl {
    url = "https://github.com/go-task/task/releases/download/v3.55.0/task_darwin_arm64.tar.gz";
    sha256 = "d6629cdfda5a490e4290e8cba9641c12fe50c7a821689462fc76a1b83ade4c82";
  };

  github-release = pkgs.stdenv.mkDerivation {
    pname = "task";
    version = "v3.55.0";

    src = tarball;
    dontUnpack = true;

    installPhase = ''
      mkdir -p $out/bin
      tar -xzf $src
      install -Dm755 task $out/bin/task
    '';
  };

in
{
  home.packages = [ github-release ];
}
