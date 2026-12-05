{ lib, buildGoModule }:

buildGoModule {
  pname = "portal";
  version = "0.1";
  src = ./.;
  vendorHash = lib.fakeHash; # first build fails and prints the real hash; paste it here
  meta.mainProgram = "portal";
}
