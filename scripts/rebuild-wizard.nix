{ lib
, writeShellApplication
, coreutils
, diffutils
, gnugrep
, procps
, util-linux
}:

writeShellApplication {
  name = "rebuild-wizard";
  runtimeInputs = [ coreutils diffutils gnugrep procps util-linux ];
  text = lib.removePrefix "#!/usr/bin/env bash\n" (builtins.readFile ./rebuild-wizard.sh);
}
