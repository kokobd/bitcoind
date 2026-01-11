{
  description = "bitcoin docker images";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-25.11";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-utils,
    }:
    flake-utils.lib.eachDefaultSystem (
      system:
      let
        pkgs = import nixpkgs { inherit system; };

        bitcoinConf = pkgs.writeText "bitcoin.conf" ''
          # Network configuration
          chain=main

          # Server mode
          server=1

          # RPC configuration
          rpcbind=0.0.0.0
          rpcallowip=0.0.0.0/0
          rpcport=8332

          # P2P configuration
          bind=0.0.0.0
          port=8333

          # Docker-specific settings
          printtoconsole=1
        '';
      in
      {
        packages = {
          "image/bitcoind" = pkgs.dockerTools.buildImage {
            name = "bitcoind";
            tag = "latest";

            config = {
              Cmd = [
                "${pkgs.bitcoind-knots}/bin/bitcoind"
                "-conf=${bitcoinConf}"
                "-datadir=/var/lib/bitcoin"
              ];

              Volumes = {
                "/var/lib/bitcoin" = { };
              };

              ExposedPorts = {
                "8332/tcp" = { }; # RPC
                "8333/tcp" = { }; # P2P
              };
            };
          };

          "image/electrs" = pkgs.dockerTools.buildImage {
            name = "electrs";
            tag = "latest";

            config = {
              Cmd = [
                "${pkgs.electrs}/bin/electrs"
                "--network=bitcoin"
                "--daemon-rpc-addr=bitcoind:8332"
                "--daemon-p2p-addr=bitcoind:8333"
                "--electrum-rpc-addr=0.0.0.0:50001"
                "--db-dir=/var/lib/electrs"
                "--cookie-file=/var/lib/bitcoin/.cookie"
                "--log-filters=INFO"
              ];

              Volumes = {
                "/var/lib/electrs" = { };
                "/var/lib/bitcoin" = { };
              };

              ExposedPorts = {
                "50001/tcp" = { };
              };
            };
          };
        };
      }
    );
}
