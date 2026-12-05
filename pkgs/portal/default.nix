{ lib, buildGoModule }:

buildGoModule {
  pname = "portal";
  version = "0.1";
  src = ./.;
  vendorHash = "sha256-y+3dL8WEiN4PDHLX9/iNijS20wUheiJ+mZrM7af69G0=";
  meta.mainProgram = "portal";
}
