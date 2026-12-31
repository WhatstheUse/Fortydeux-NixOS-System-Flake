"""Desktop notifications shared by the dictation daemons and stop commands."""

import socket
import subprocess
import sys
import time


class DictationNotification:
    def __init__(self, backend, notification_id=0):
        self.backend = backend
        self.id = notification_id

    def show(self, phase, expiry_ms):
        try:
            result = subprocess.run(
                ["@notify_send@", "--app-name=Voice Dictation", "--transient",
                 "--print-id", f"--replace-id={self.id}", f"--expire-time={expiry_ms}",
                 "--icon=audio-input-microphone", f"{phase}…", self.backend],
                check=True, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL,
                text=True, timeout=1,
            )
            self.id = int(result.stdout.strip())
        except (OSError, subprocess.SubprocessError, ValueError):
            # Recording and typing must also work without a notification server.
            pass

    def take_id(self):
        notification_id = self.id
        self.id = 0
        return notification_id

    def close(self):
        notification_id = self.take_id()
        if notification_id:
            try:
                subprocess.run(
                    ["@gdbus@", "call", "--session",
                     "--dest", "org.freedesktop.Notifications",
                     "--object-path", "/org/freedesktop/Notifications",
                     "--method", "org.freedesktop.Notifications.CloseNotification",
                     str(notification_id)],
                    stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=1,
                )
            except (OSError, subprocess.SubprocessError):
                pass


def request(socket_path, command):
    with socket.socket(socket.AF_UNIX) as connection:
        connection.settimeout(30)
        connection.connect(socket_path)
        connection.sendall(command.encode())
        with connection.makefile("rb") as response:
            return response.read().decode("utf-8", errors="replace")


def stop_and_type(socket_path, backend, *typer):
    try:
        response = request(socket_path, "stop-with-notification")
        if response == "unknown_command":
            # Home Manager can install a new wrapper while an old daemon is running.
            notification_id, transcript = 0, request(socket_path, "stop")
        else:
            header, _, transcript = response.partition("\n")
            notification_id = int(header)
    except (OSError, ValueError) as error:
        print(f"{backend} dictation stop failed: {error}", file=sys.stderr)
        return 1

    notice = DictationNotification(backend, notification_id)
    try:
        text = transcript.partition("\n")[0]
        if not text or text in ("ok", "no_result"):
            return 0

        notice.show("Typing", expiry_ms=30000)
        visible_until = time.monotonic() + 0.8
        result = subprocess.run([*typer, "--", text])
        if notice.id:
            time.sleep(max(0, visible_until - time.monotonic()))
        return result.returncode
    finally:
        notice.close()


if __name__ == "__main__":
    sys.exit(stop_and_type(*sys.argv[1:]))
