{ config, lib, pkgs, ... }:
let
  # The pinned nixpkgs package requests an incompatible system libgit2.
  convco = pkgs.stdenvNoCC.mkDerivation {
    pname = "convco";
    version = "0.7.2";
    src = pkgs.fetchurl {
      url = "https://github.com/convco/convco/releases/download/v0.7.2/convco-v0.7.2-x86_64-unknown-linux-musl.tar.gz";
      sha256 = "a34797bb6867d3444cce9466c96d49abea4cecd02cac12dce218b637570fd0d4";
    };
    dontBuild = true;
    installPhase = ''
      install -Dm755 convco "$out/bin/convco"
    '';
  };
  instanceId = builtins.substring 0 12 (builtins.hashString "sha256" config.devenv.root);
  apiHostname = "api.fortune-pies-${instanceId}.localhost";
  database = "prediction_pies";
  port = toString config.processes.api.ports.http.value;
  dbPort = toString config.env.PGPORT;
  socket = config.services.postgres.settings.unix_socket_directories;
in
{
  languages.rust.enable = true;

  services.postgres = {
    enable = true;
    initialDatabases = [ { name = database; } ];
    listen_addresses = "127.0.0.1";
    port = 5432;
    hbaConf = ''
      local all all peer
      host prediction_pies pies 127.0.0.1/32 scram-sha-256
    '';
  };

  packages = [ convco ] ++ (with pkgs; [
    sqlx-cli xh direnv prek mdformat shfmt shellcheck
    gnupg pass secretspec fzf zstd xclip
  ]);

  env = {
    API_URL = "http://${apiHostname}";
    DATABASE_URL = "postgresql://pies@127.0.0.1:${dbPort}/${database}";
    PGDATABASE = database;
    PGSOCKET = socket;
    PORT = port;
  };

  process.proxy.enable = true;
  processes.postgres.ready.exec = lib.mkForce ''
    test -f "$PGDATA/.devenv_initialized" &&
      PGHOST="$PGSOCKET" psql -X -d template1 -Atqc "SELECT 1" >/dev/null
  '';

  tasks."app:migrate" = {
    exec = ''
      export DATABASE_URL="postgresql://$(id -un)@localhost/${database}?host=$PGSOCKET&port=$PGPORT"
      exec sqlx migrate run
    '';
    after = [ "devenv:processes:postgres@ready" ];
  };
  tasks."app:db-role" = {
    exec = "secretspec run --profile development -- bash scripts/db-role.sh";
    after = [ "app:migrate" ];
  };
  processes.api = {
    exec = "secretspec run --profile development -- cargo run --locked";
    after = [ "app:db-role" ];
    ports.http.allocate = 3000;
    proxy.hostname = apiHostname;
    ready.http.get = {
      host = "127.0.0.1";
      port = config.processes.api.ports.http.value;
      path = "/pie";
    };
  };

  scripts.fmt.exec = "bash ${lib.escapeShellArg "${config.devenv.root}/scripts/quality.sh"} fmt";
  scripts.chk.exec = "bash ${lib.escapeShellArg "${config.devenv.root}/scripts/quality.sh"} chk";
}
