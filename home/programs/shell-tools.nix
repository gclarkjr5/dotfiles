{ config, pkgs, ... }:

{
  home.packages = with pkgs; [
    fd
    ripgrep
    zoxide
    fzf
    bat
    jless
    file
    poppler
    jq
    zip
    _7zz
    bash
    gh
    k9s
    uv
    terraform
    tflint
    go-task
    vscode-extensions.llvm-org.lldb-vscode
    awscli2
    azure-cli
    google-cloud-sdk
    kubectl
    docker
    docker-compose
    ruff
    ty
    # pre-commit
    prek
    nixfmt-rfc-style
    buf
    duckdb
    mkcert
    fnm
    mdbook
    cargo-tauri
    curl
    ngrok
    git-cliff
    claude-code
    hadolint
    yq-go
    git-lfs
    rclone
  ];

}
