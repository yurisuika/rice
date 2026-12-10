let
  userKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFzp9i67gvnuA3g9U4KCUsfDnVqJHinsRPqJzqZ+WXxb yuri@oppai";
in
{
  "curseforge-token.age".publicKeys = [ userKey ];
  "modrinth-token.age".publicKeys = [ userKey ];
}