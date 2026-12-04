{ lib, ... }:
{
  imports = [
    ../modules/cli-tui
    ../modules/development
    ../modules/desktop
    ../modules/media
    ../modules/security
    ../modules/shared
  ];

  system.activationScripts.userAvatar = ''
      mkdir -p /var/lib/AccountsService/{icons,users}
      cp ${../assets/joshua.png} /var/lib/AccountsService/icons/joshua
      chmod 644 /var/lib/AccountsService/icons/joshua
      cat > /var/lib/AccountsService/users/joshua << 'EOF'
    [User]
    Icon=/var/lib/AccountsService/icons/joshua
    EOF
  '';
}
