{ lib, pkgs, ... }:
let
  audioPresets = ./easyeffects;
  autoload = device: route: preset: {
    text = builtins.toJSON {
      inherit device;
      device-description = "Ryzen HD Audio Controller Analog Stereo";
      # EasyEffects matches the route description, not the ALSA port name.
      device-profile = route;
      preset-name = preset;
    };
  };

  microphone = "alsa_input.pci-0000_c4_00.6.analog-stereo";
  passthrough = {
    blocklist = [ ];
    plugins_order = [ ];
  };

  # FlowMic expects 30% hardware gain; never adjust the default/external source.
  setMicrophoneVolume = pkgs.writeShellScript "uhdflow-microphone-volume" ''
    for _ in {1..50}; do
      id=$(${lib.getExe' pkgs.pipewire "pw-dump"} | ${lib.getExe pkgs.gawk} -v name=${lib.escapeShellArg microphone} '
        /^    "id": [0-9]+,/ { id = $2; sub(/,$/, "", id) }
        /"type":/ { type = $2 }
        index($0, "\"node.name\": \"" name "\"") && type ~ /Node/ { print id; exit }
      ')
      if [ -n "$id" ] && ${lib.getExe' pkgs.wireplumber "wpctl"} set-volume "$id" 0.30 2>/dev/null; then
        exit 0
      fi
      ${lib.getExe' pkgs.coreutils "sleep"} 0.1
    done
    echo "Built-in microphone unavailable; leaving other source volumes unchanged." >&2
  '';
  speaker = "alsa_output.pci-0000_c4_00.6.analog-stereo";
in
{
  home-manager.users.uhdbits = {
    services.easyeffects = {
      enable = true;
      # Autoload chooses each pipeline independently. Do not force a startup
      # preset, which could apply speaker/mic processing to an external device.
      extraPresets.Bypass = {
        input = passthrough;
        output = passthrough;
      };
      settings = {
        EffectsPipelines = {
          bypass = false;
          processAllInputs = true;
          processAllOutputs = true;
        };
        StreamInputs = {
          listenToMic = false;
          # Start with an empty chain until device-specific autoload runs.
          plugins = null;
          useDefaultInputDevice = true;
        };
        StreamOutputs = {
          plugins = null;
          useDefaultOutputDevice = true;
        };
        Window = {
          inputAutoloadingFallbackPreset = "Bypass";
          inputAutoloadingUsesFallback = true;
          outputAutoloadingFallbackPreset = "Bypass";
          outputAutoloadingUsesFallback = true;
          # Avoid keeping the previous device's effects during an autoload delay.
          presetsAutoloadInterval = 0;
        };
      };
    };

    systemd.user.services = {
      easyeffects.Unit = {
        After = [ "uhdflow-microphone-volume.service" ];
        Wants = [ "uhdflow-microphone-volume.service" ];
      };
      uhdflow-microphone-volume = {
        Service = {
          ExecStart = "${setMicrophoneVolume}";
          Type = "oneshot";
        };
        Unit = {
          After = [ "wireplumber.service" ];
          Before = [ "easyeffects.service" ];
          Description = "Set the built-in Flow Z13 microphone gain for FlowMic";
          Wants = [ "wireplumber.service" ];
        };
      };
    };

    xdg.dataFile = {
      # Matching the port as well as the node excludes wired headphones on the
      # same sound card. USB, Bluetooth, HDMI and unknown ports use Bypass.
      "easyeffects/autoload/input/${microphone}:Internal Microphone.json" =
        autoload microphone "Internal Microphone"
          "FlowMic";
      "easyeffects/autoload/output/${speaker}:Speakers.json" = autoload speaker "Speakers" "IRZ13 Flow";

      # Local copies from Naomarik/Z13-StrixHalo-Omarchy at
      # bd9735a594d0b55d2a4e1aa3739602bc0cd61ade.
      "easyeffects/input/FlowMic.json".source = "${audioPresets}/input/FlowMic.json";
      "easyeffects/irs/ir1.irs".source = "${audioPresets}/irs/ir1.irs";
      "easyeffects/output/IRZ13 Flow.json".source = "${audioPresets}/output/IRZ13 Flow.json";
    };
  };
}
