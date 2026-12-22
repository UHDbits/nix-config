{ pkgs, ... }:
let
  warpName = "Cloudflare WARP";
  warpProfile = "/etc/NetworkManager/system-connections/cloudflare-warp.nmconnection";
in
{
  # WARP is turned on by hand and only for the current network: any other connection
  # going up or down (including suspend and resume) turns it off again.
  networking.networkmanager.dispatcherScripts = [
    {
      source = pkgs.writeShellScript "cloudflare-warp-dispatcher" ''
        interface=$1 event=$2
        [ "$interface" != cloudflare-warp ] || exit 0

        case "$event" in
          up | down)
            ${pkgs.networkmanager}/bin/nmcli --wait 0 connection down id '${warpName}' >/dev/null 2>&1
            ;;
        esac

        if [ "$event" = up ] || [ "$event:''${CONNECTIVITY_STATE:-}" = connectivity-change:FULL ]; then
          ${pkgs.systemd}/bin/systemctl --no-block start cloudflare-warp-setup.service
        fi
      '';
    }
  ];

  # Started by the dispatcher once there is a network, until the profile exists.
  systemd.services.cloudflare-warp-setup = {
    description = "Generate the Cloudflare WARP NetworkManager profile";
    path = [
      pkgs.networkmanager
      pkgs.wgcf
    ];
    script = ''
      set -o pipefail

      [ -s wgcf-account.toml ] || wgcf register --accept-tos
      [ -s wgcf-profile.conf ] || wgcf generate

      # Fails when the value is missing.
      profile_value() {
        sed -n "s/^$1 = //p" wgcf-profile.conf | grep .
      }

      private_key=$(profile_value PrivateKey)
      addresses=$(profile_value Address)
      public_key=$(profile_value PublicKey)
      endpoint=$(profile_value Endpoint)

      nmcli --offline connection add \
        type wireguard \
        con-name '${warpName}' \
        ifname cloudflare-warp \
        autoconnect no \
        -- \
        wireguard.private-key "$private_key" \
        wireguard.mtu 1280 \
        wireguard.peer-routes yes \
        wireguard.peers "$public_key endpoint=$endpoint allowed-ips=0.0.0.0/0;::/0" \
        ipv4.method manual \
        ipv4.addresses "''${addresses%%,*}" \
        ipv4.dns "1.1.1.1,1.0.0.1" \
        ipv6.method manual \
        ipv6.addresses "''${addresses#*, }" \
        ipv6.dns "2606:4700:4700::1111,2606:4700:4700::1001" \
        > cloudflare-warp.nmconnection

      mv cloudflare-warp.nmconnection '${warpProfile}'
      nmcli connection reload
      nmcli connection show '${warpName}' >/dev/null
    '';
    serviceConfig = {
      StateDirectory = "NetworkManager/wgcf";
      StateDirectoryMode = "0700";
      Type = "oneshot";
      UMask = "0077";
      WorkingDirectory = "%S/NetworkManager/wgcf";
    };
    unitConfig.ConditionPathExists = "!${warpProfile}";
  };
}
