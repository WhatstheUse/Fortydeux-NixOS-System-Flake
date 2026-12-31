{ pkgs, lib }:
let
  source = pkgs.writeTextDir "dictation_notifications.py" (builtins.replaceStrings
    [ "@notify_send@" "@gdbus@" ]
    [ (lib.getExe' pkgs.libnotify "notify-send") (lib.getExe' pkgs.glib "gdbus") ]
    (builtins.readFile ./dictation_notifications.py));
in
{
  pythonPath = source;

  stopScript = { name, socket, backend, typer }: pkgs.writeShellScriptBin name ''
    exec ${lib.getExe pkgs.python313} ${source}/dictation_notifications.py \
      ${lib.escapeShellArgs ([ socket backend ] ++ typer)}
  '';
}
