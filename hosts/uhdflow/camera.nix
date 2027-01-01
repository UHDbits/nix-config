{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (config.boot) kernelPackages;
  inherit (kernelPackages) kernel;

  src = pkgs.fetchFromGitHub {
    owner = "Terminus-star";
    repo = "asus-gz302-ov13b10-isp4";
    rev = "0762a82278b5e0f1a02a26e03685d99b98247cef";
    hash = "sha256-2AW3JXrCUZov0z2xtCmWajJWOQjMi+fJMyTDbqGMVRU=";
  };

  # Extracted from the Windows partition; kept out of git and registered via nix-store --add-fixed.
  winFiles = pkgs.requireFile {
    name = "gz302-camera-win.tar";
    hash = "sha256-NJvj3wXeFFtcZwGag/zdQ8+Lt4rLcRvnQV65DJPdWBE=";
    message = ''
      Missing proprietary Windows camera driver archive. Run:
        sudo nix-store --add-fixed sha256 /persist/firmware/gz302-camera-win.tar
    '';
  };

  # Adds _CID "OMNI5C10" to \_SB.CAMB (OMNI13B1) so stock amdgpu brings up ISP4.
  acpiOverride =
    pkgs.runCommand "gz302-camera-acpi.img"
      {
        nativeBuildInputs = [
          pkgs.acpica-tools
          pkgs.cpio
        ];
      }
      ''
        mkdir -p root/kernel/firmware/acpi
        iasl -p root/kernel/firmware/acpi/gz302-camb-cid ${src}/acpi/gz302-camb-cid.asl
        (cd root && find kernel | sort | cpio -o -H newc -R 0:0 --reproducible > $out)
      '';

  cameraFirmware =
    pkgs.runCommand "gz302-camera-firmware"
      {
        nativeBuildInputs = [
          (pkgs.python3.withPackages (ps: [ ps.unicorn ]))
          pkgs.zstd
        ];
      }
      ''
        mkdir -p win out $out/lib/firmware/amdgpu $out/share/gz302-camera
        tar -xf ${winFiles} -C win

        python3 -I - ${src}/tools <<'EOF'
        import sys
        sys.path.insert(0, sys.argv[1])
        import gen_phy_seq, gen_script, gen_sensor_prop

        # Address offsets for Windows amdcamera.sys 11.4.2.1653 (newer than upstream's tested build).
        amdcamera_sha = {"e35401f73cb5eb74cbdf5d01b55cf195d9b3872cda9b11739e61ccf8bd8e6b24"}
        gen_script.ASM_FN = 0x14005E880
        gen_script.TESTED = amdcamera_sha
        gen_phy_seq.PHY_FN = 0x1400536D4
        gen_phy_seq.RMW_FN = 0x14005146C
        gen_phy_seq.TESTED = amdcamera_sha

        out = "${placeholder "out"}/lib/firmware/amdgpu"
        open(f"{out}/gz302-ov13b-script.bin", "wb").write(
            gen_script.generate("win/amdcamera.sys", "win/asm_OV13B.asm")[0]
        )
        open(f"{out}/gz302-ov13b-phy-seq.bin", "wb").write(
            gen_phy_seq.generate("win/amdcamera.sys")[0]
        )
        open(f"{out}/gz302-ov13b-sensor-prop.bin", "wb").write(
            gen_sensor_prop.generate("win/sensorOV13B.sys")[0]
        )
        EOF

        stock=${pkgs.linux-firmware}/lib/firmware/amdgpu/isp_4_1_1.bin
        [ -e "$stock" ] || stock="$stock.zst"
        python3 -I ${src}/tools/build_winfw.py --linux-fw "$stock" --windows-dir win \
          --out-dir out/img --tag srx_h
        cp out/img/isp_4_1_1_srx_h.bin $out/lib/firmware/amdgpu/isp_4_1_1.bin

        # Kept outside lib/firmware so NixOS's firmware compressor leaves it uncompressed
        # for amd_isp4_capture's direct kernel_read_file_from_path(tuning_file) call.
        cp win/OV13B_3001_ROG_SRX.atb $out/share/gz302-camera/OV13B_3001_ROG_SRX.atb
      '';

  cameraModules = kernel.stdenv.mkDerivation {
    pname = "gz302-camera-modules";
    version = "0.4.1-${kernel.version}";
    inherit src;
    sourceRoot = "${src.name}/aur/gz302-camera-dkms";
    # Linux 7.4 added `const struct v4l2_subdev_client_info *ci` as the 2nd arg to pad `set_fmt`
    # (NULL is valid for in-kernel calls). Drop once upstream updates for 7.4+.
    postPatch = lib.optionalString (lib.versionAtLeast kernel.version "7.4") ''
      substituteInPlace isp4_subdev.c \
        --replace-fail \
          'static int isp4sd_set_pad_format(struct v4l2_subdev *sd,' \
          'static int isp4sd_set_pad_format(struct v4l2_subdev *sd, const struct v4l2_subdev_client_info *ci,'
      substituteInPlace isp4_video.c \
        --replace-fail \
          'v4l2_subdev_call(sdev, pad, set_fmt, NULL, &fmt)' \
          'v4l2_subdev_call(sdev, pad, set_fmt, NULL, NULL, &fmt)'
      substituteInPlace ov13b10.c \
        --replace-fail \
          'ov13b10_set_pad_format(struct v4l2_subdev *sd,' \
          'ov13b10_set_pad_format(struct v4l2_subdev *sd, const struct v4l2_subdev_client_info *ci,'
    '';
    nativeBuildInputs = kernel.moduleBuildDependencies;
    makeFlags = kernelPackages.kernelModuleMakeFlags ++ [
      "-C"
      "${kernel.dev}/lib/modules/${kernel.modDirVersion}/build"
      "M=$(PWD)"
      "INSTALL_MOD_PATH=${placeholder "out"}"
      "INSTALL_MOD_DIR=updates"
      "DEPMOD=true"
    ];
    buildFlags = [ "modules" ];
    installTargets = [ "modules_install" ];
  };
in
{
  boot = {
    extraModprobeConfig = ''
      options amd_isp4_capture tuning_file=${cameraFirmware}/share/gz302-camera/OV13B_3001_ROG_SRX.atb
    '';
    extraModulePackages = [ cameraModules ];
    initrd.prepend = [ "${acpiOverride}" ];
  };

  # Precedence goes to the first package in hardware.firmware so our isp_4_1_1.bin wins.
  hardware.firmware = lib.mkBefore [ cameraFirmware ];

  # Only needed at build time, so nh clean would delete it and break the next rebuild.
  system.extraDependencies = [ winFiles ];

  # Unbind uvcvideo from the front webcam's IR interface (keeps the 5M RGB camera on interface 00).
  services.udev.extraRules = ''
    ACTION=="add|bind", SUBSYSTEM=="usb", DRIVER=="uvcvideo", ATTRS{idVendor}=="636e", ATTRS{idProduct}=="0bda", ATTR{bInterfaceNumber}=="02", ATTR{driver/unbind}="%k"
  '';
}
