# Used by modules/features/nix.nix and, before those settings exist, by
# scripts/install-host.sh. Not nixConfig in flake.nix: Nix warns on every
# command when an untrusted user's flake sets trusted-public-keys.
{
  extra-substituters = [
    "https://cache.lantian.pub/lantian"
    "https://cache.numtide.com"
    "https://nix-amd-ai.cachix.org"
    "https://nix-community.cachix.org"
    "https://z13helper.cachix.org"
  ];
  extra-trusted-public-keys = [
    "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ="
    "nix-amd-ai.cachix.org-1:F4OU4vw/lV2oiG6SBHZ+nqjl4EFJuqI4X9A7pvaBmhQ="
    "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    "z13helper.cachix.org-1:61FSuMX5PXPjeOcHBnYpjcCkGpWANoahaubcLYEn9HA="
  ];
}
