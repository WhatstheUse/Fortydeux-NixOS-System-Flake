{ config, lib, pkgs, ... }:
let
  notifications = import ./dictation-notifications.nix { inherit pkgs lib; };
  # Python env with faster-whisper + deps
  py = pkgs.python313.override {
    packageOverrides = self: super: {
      coloredlogs = super.coloredlogs.overridePythonAttrs (old: {
        doCheck = false;  # disable upstream tests that fail in sandbox
      });
    };
  };
  # Shared Python env - includes all packages needed by both whisper systems
  pyEnvWhisper = pkgs.python313.withPackages (ps: with ps; [
    faster-whisper   # for faster-whisper daemon
    sounddevice      # for real-time audio capture (both systems)
    soundfile        # for reading wavs (both systems)
    numpy           # for audio processing (both systems)
  ]);
  
  # Daemon script
  faster-whisper-daemon = pkgs.writeShellScriptBin "faster-whisper-daemon" ''
    export WHISPER_MODEL="${config.services.dictation-faster.model}"
    export WHISPER_LANGUAGE="${config.services.dictation-faster.language}"
    export WHISPER_DEVICE="${config.services.dictation-faster.device}"
    export PYTHONPATH="${notifications.pythonPath}''${PYTHONPATH:+:$PYTHONPATH}"
    exec ${pyEnvWhisper}/bin/python - << 'DAEMON_PY'
#!/usr/bin/env python3
"""
Real-time whisper transcription daemon.
Keeps model loaded and processes audio via Unix socket communication.
"""

import asyncio
import json
import os
import socket
import sys
import tempfile
import threading
import time
from pathlib import Path
import numpy as np
import sounddevice as sd
import soundfile as sf
from faster_whisper import WhisperModel
from dictation_notifications import DictationNotification

class WhisperDaemon:
    def __init__(self, model_size="tiny", language="en", device="cpu"):
        self.model_size = model_size
        self.language = language
        self.device = device
        self.model = None
        self.socket_path = "/tmp/faster-whisper-daemon.sock"
        self.recording = False
        self.processing = False
        self.notification = DictationNotification("Faster-Whisper")
        self.audio_buffer = []
        self.sample_rate = 16000
        self.min_audio_length = 0.5  # Minimum 0.5s before transcription
        self.start_time = time.time()  # Track daemon uptime
        
        # Logging setup with rotation
        self.log_path = "/tmp/faster-whisper-daemon.log"
        self._rotate_log_if_needed()
        self.log_file = open(self.log_path, "a")
        
    def log(self, message):
        timestamp = time.strftime("%Y-%m-%d %H:%M:%S")
        print(f"[{timestamp}] {message}", file=self.log_file, flush=True)
        
    def _rotate_log_if_needed(self):
        """Rotate log file if it gets too large (>1MB)."""
        try:
            if os.path.exists(self.log_path) and os.path.getsize(self.log_path) > 1024 * 1024:
                backup_path = f"{self.log_path}.old"
                if os.path.exists(backup_path):
                    os.unlink(backup_path)
                os.rename(self.log_path, backup_path)
        except Exception:
            pass  # Don't fail if rotation fails
            
    def debug(self, message):
        # Only log debug messages if WHISPER_DEBUG is set
        if os.environ.get("WHISPER_DEBUG"):
            self.log(f"DEBUG: {message}")
        
    async def load_model(self):
        """Load the Whisper model once at startup."""
        self.log(f"Loading Whisper model: {self.model_size}, device: {self.device}")
        try:
            compute_type = "int8" if self.device == "cpu" else "float16"
            self.model = WhisperModel(self.model_size, device=self.device, compute_type=compute_type)
            self.log("Model loaded successfully")
        except Exception as e:
            self.log(f"Failed to load model: {e}")
            sys.exit(1)
            
    def start_recording(self):
        """Start audio recording in background thread."""
        if self.recording:
            self.debug("Already recording, ignoring start command")
            return
            
        self.log("Starting recording")
        self.recording = True
        self.audio_buffer = []
        
        def record_callback(indata, frames, time, status):
            if status:
                self.debug(f"Audio callback status: {status}")
            if self.recording:
                self.audio_buffer.append(indata.copy())
                
        try:
            self.stream = sd.InputStream(
                samplerate=self.sample_rate,
                channels=1,
                dtype=np.float32,
                callback=record_callback,
                blocksize=512,   # Smaller blocks for lower latency
                device=None  # Use default input device
            )
            self.stream.start()
            self.debug("Audio stream started")
            self.notification.show("Recording", expiry_ms=120000)
        except Exception as e:
            self.log(f"Failed to start recording: {e}")
            self.recording = False
            
    def stop_recording_and_transcribe(self):
        """Stop recording and transcribe the audio buffer."""
        if not self.recording:
            self.debug("Not recording, ignoring stop command")
            return ""
            
        self.log("Transcribing")
        self.recording = False
        self.processing = True
        
        try:
            self.stream.stop()
            self.stream.close()
        except Exception as e:
            self.log(f"Error stopping stream: {e}")

        self.notification.show("Transcribing", expiry_ms=35000)
            
        if not self.audio_buffer:
            self.debug("No audio data recorded")
            return ""
            
        # Concatenate audio buffer
        audio_data = np.concatenate(self.audio_buffer, axis=0)
        duration = len(audio_data) / self.sample_rate
        self.debug(f"Recorded {len(audio_data)} samples ({duration:.2f}s)")
        
        # Skip transcription if too short
        if duration < self.min_audio_length:
            self.debug(f"Audio too short ({duration:.2f}s), skipping")
            return ""
            
        # Memory safety: limit max recording length to 60 seconds
        max_samples = 60 * self.sample_rate
        if len(audio_data) > max_samples:
            self.log(f"Recording too long ({duration:.1f}s), truncating to 60s")
            audio_data = audio_data[-max_samples:]
        
        # Save to temporary file for Whisper (it expects file input)
        with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp_file:
            sf.write(tmp_file.name, audio_data, self.sample_rate)
            
            try:
                # Transcribe
                self.debug("Starting transcription")
                segments, info = self.model.transcribe(
                    tmp_file.name,
                    language=self.language,
                    vad_filter=False,  # Skip VAD for speed
                    beam_size=1,
                    temperature=0.0,   # Deterministic output
                    condition_on_previous_text=False  # Don't use context
                )
                
                result = " ".join(s.text.strip() for s in segments).strip()
                self.log(f"Result: '{result}'")
                return result
                
            except Exception as e:
                self.log(f"Transcription failed: {e}")
                return ""
            finally:
                # Clean up temp file and audio buffer
                try:
                    os.unlink(tmp_file.name)
                except:
                    pass
                # Clear buffer to prevent memory leaks
                self.audio_buffer = []
                    
    async def handle_client(self, reader, writer):
        """Handle client connections via Unix socket."""
        try:
            data = await reader.read(1024)
            command = data.decode().strip()
            self.log(f"Received command: {command}")
            
            if command == "start":
                self.start_recording()
                response = "ok"
            elif command in ("stop", "stop-with-notification"):
                result = ""
                try:
                    result = self.stop_recording_and_transcribe()
                finally:
                    self.processing = False
                    if command == "stop" or not result:
                        self.notification.close()
                response = result if result else "no_result"
                if command == "stop-with-notification":
                    response = f"{self.notification.take_id()}\n{response}"
            elif command == "status":
                uptime = time.time() - self.start_time
                if self.processing:
                    status = "processing"
                elif self.recording:
                    status = "recording"
                else:
                    status = "idle"
                response = f"{status} (uptime: {uptime/3600:.1f}h)"
                
                # Auto-shutdown after 24 hours
                if uptime > 24 * 3600:
                    self.log("Auto-shutdown after 24h uptime")
                    self.notification.close()
                    response = "shutting_down_old"
                    writer.write(response.encode())
                    await writer.drain()
                    writer.close()
                    await writer.wait_closed()
                    os._exit(0)
            elif command == "shutdown":
                self.log("Shutdown requested")
                self.notification.close()
                response = "ok"
                writer.write(response.encode())
                await writer.drain()
                writer.close()
                await writer.wait_closed()
                os._exit(0)
            else:
                response = "unknown_command"
                
            self.log(f"Sending response: {response[:50]}...")
            writer.write(response.encode())
            await writer.drain()
            writer.close()
            await writer.wait_closed()
            
        except Exception as e:
            self.log(f"Error handling client: {e}")
        finally:
            writer.close()
            
    async def run_server(self):
        """Run the Unix socket server."""
        # Clean up any existing socket
        try:
            os.unlink(self.socket_path)
        except FileNotFoundError:
            pass
            
        # Ensure socket directory exists
        os.makedirs(os.path.dirname(self.socket_path), exist_ok=True)
            
        server = await asyncio.start_unix_server(
            self.handle_client,
            path=self.socket_path
        )
        
        self.log(f"Listening on {self.socket_path}")
        
        async with server:
            await server.serve_forever()
            
    async def run(self):
        """Main daemon loop."""
        self.log("Whisper daemon starting")
        await self.load_model()
        await self.run_server()

def main():
    # Get config from environment or defaults
    model_size = os.environ.get("WHISPER_MODEL", "tiny")
    language = os.environ.get("WHISPER_LANGUAGE", "en") 
    device = os.environ.get("WHISPER_DEVICE", "cpu")
    
    daemon = WhisperDaemon(model_size, language, device)
    
    try:
        asyncio.run(daemon.run())
    except KeyboardInterrupt:
        daemon.log("Daemon shutdown requested")
    except Exception as e:
        daemon.log(f"Daemon crashed: {e}")
        sys.exit(1)
    finally:
        daemon.notification.close()

if __name__ == "__main__":
    main()
DAEMON_PY
  '';


  # New daemon-based scripts
  dictate-fw-ptt-start = pkgs.writeShellScriptBin "dictate-fw-ptt-start" ''
    SOCKET="/tmp/faster-whisper-daemon.sock"
    

    
    # Check if daemon is running and responsive
    if [ ! -S "$SOCKET" ] || ! echo "status" | ${pkgs.socat}/bin/socat -T 2 - UNIX-CONNECT:"$SOCKET" >/dev/null 2>&1; then
      echo "Starting faster-whisper daemon..." >&2
      # Clean up any stale processes
      pkill -f faster-whisper-daemon || true
      rm -f "$SOCKET"
      
      ${faster-whisper-daemon}/bin/faster-whisper-daemon &
      # Wait for socket to appear and be responsive
      for i in 1 2 3 4 5 6 7 8 9 10; do
        if [ -S "$SOCKET" ] && echo "status" | ${pkgs.socat}/bin/socat -T 2 - UNIX-CONNECT:"$SOCKET" >/dev/null 2>&1; then
          break
        fi
        sleep 0.5
      done
      if [ ! -S "$SOCKET" ]; then
        echo "Failed to start daemon" >&2
        exit 1
      fi
    fi
    
    # Send start command
    echo "start" | ${pkgs.socat}/bin/socat -T 5 - UNIX-CONNECT:"$SOCKET" >/dev/null 2>&1
  '';

  dictate-fw-ptt-stop = notifications.stopScript {
    name = "dictate-fw-ptt-stop";
    socket = "/tmp/faster-whisper-daemon.sock";
    backend = "Faster-Whisper";
    typer = [ (lib.getExe pkgs.wtype) ];
  };
  
  # Daemon management scripts
  faster-whisper-daemon-start = pkgs.writeShellScriptBin "faster-whisper-daemon-start" ''
    SOCKET="/tmp/faster-whisper-daemon.sock"
    if [ -S "$SOCKET" ]; then
      echo "Daemon already running"
      exit 0
    fi
    echo "Starting faster-whisper daemon..."
    ${faster-whisper-daemon}/bin/faster-whisper-daemon &
  '';
  
  faster-whisper-daemon-stop = pkgs.writeShellScriptBin "faster-whisper-daemon-stop" ''
    SOCKET="/tmp/faster-whisper-daemon.sock"
    if [ -S "$SOCKET" ]; then
      echo "shutdown" | ${pkgs.socat}/bin/socat - UNIX-CONNECT:"$SOCKET" >/dev/null 2>&1
      sleep 1
      rm -f "$SOCKET"
    fi
    pkill -f faster-whisper-daemon || true
  '';

  # Toggle script for single keybinding
  dictate-fw-ptt-toggle = pkgs.writeShellScriptBin "dictate-fw-ptt-toggle" ''
    SOCKET="/tmp/faster-whisper-daemon.sock"
    
    # Check daemon status
    if [ -S "$SOCKET" ]; then
      STATUS="$(echo "status" | ${pkgs.socat}/bin/socat -T 2 - UNIX-CONNECT:"$SOCKET" 2>/dev/null || echo "idle")"
      if [[ "$STATUS" == *"recording"* ]]; then
        # Currently recording, so stop
        ${dictate-fw-ptt-stop}/bin/dictate-fw-ptt-stop
      else
        # Not recording, so start
        ${dictate-fw-ptt-start}/bin/dictate-fw-ptt-start
      fi
    else
      # Daemon not running, start recording
      ${dictate-fw-ptt-start}/bin/dictate-fw-ptt-start
    fi
  '';

  # Auto-stop recording after timeout (push-to-talk style)
  dictate-fw-ptt-auto = pkgs.writeShellScriptBin "dictate-fw-ptt-auto" ''
    SOCKET="/tmp/faster-whisper-daemon.sock"
    TIMEOUT=''${1:-5}  # Default 5 seconds, or pass as argument
    
    # Start recording
    ${dictate-fw-ptt-start}/bin/dictate-fw-ptt-start
    
    # Wait for timeout, then stop
    sleep "$TIMEOUT"
    ${dictate-fw-ptt-stop}/bin/dictate-fw-ptt-stop
  '';

  # Waybar status widget for recording indicator
  dictate-status = pkgs.writeShellScriptBin "dictate-status" ''
    SOCKET_FW="/tmp/faster-whisper-daemon.sock"
    SOCKET_WC="/tmp/whisper-cpp-daemon.sock"
    
    # Check daemon statuses
    FW_STATUS="idle"
    WC_STATUS="idle"
    
    if [ -S "$SOCKET_FW" ]; then
      FW_STATUS="$(echo "status" | ${pkgs.socat}/bin/socat -T 1 - UNIX-CONNECT:"$SOCKET_FW" 2>/dev/null || echo "idle")"
    fi
    
    if [ -S "$SOCKET_WC" ]; then
      WC_STATUS="$(echo "status" | ${pkgs.socat}/bin/socat -T 1 - UNIX-CONNECT:"$SOCKET_WC" 2>/dev/null || echo "idle")"
    fi
    
    # Output JSON with icons directly in text
    if [[ "$FW_STATUS" == *"processing"* ]]; then
      echo '{"text": "✎", "class": "processing-fw", "tooltip": "Faster-Whisper Processing"}'
    elif [[ "$WC_STATUS" == *"processing"* ]]; then
      echo '{"text": "✎", "class": "processing-wc", "tooltip": "Whisper-CPP Processing"}'
    elif [[ "$FW_STATUS" == *"recording"* ]]; then
      echo '{"text": "⏺", "class": "recording-fw", "tooltip": "Faster-Whisper Recording"}'
    elif [[ "$WC_STATUS" == *"recording"* ]]; then
      echo '{"text": "⏺", "class": "recording-wc", "tooltip": "Whisper-CPP Recording"}'
    elif [ -S "$SOCKET_FW" ] || [ -S "$SOCKET_WC" ]; then
      echo '{"text": "🎙", "class": "ready", "tooltip": "Voice Dictation Ready"}'
    else
      echo '{"text": "𑽍", "class": "offline", "tooltip": "Voice Dictation Offline"}'
    fi
  '';



in
{
  options.services.dictation-faster = {
    enable = lib.mkEnableOption "Local push-to-talk dictation via Faster-Whisper";
    model = lib.mkOption {
      type = lib.types.str;
      default = "tiny";
      example = "small.en";
      description = "Whisper model size (tiny|base|small|medium|large-v3 or matching .ct2 conversion).";
    };
    language = lib.mkOption {
      type = lib.types.str;
      default = "en";
      description = "Language code for transcription.";
    };
    device = lib.mkOption {
      type = lib.types.str;
      default = "cpu"; # or "cuda"
      description = "CTranslate2 device (cpu or cuda).";
    };
  };

  config = lib.mkIf config.services.dictation-faster.enable {
    home.packages = with pkgs; [
      wtype
      socat   # for Unix socket communication
      faster-whisper-daemon
      faster-whisper-daemon-start
      faster-whisper-daemon-stop
      dictate-fw-ptt-start
      dictate-fw-ptt-stop
      dictate-fw-ptt-toggle
      dictate-fw-ptt-auto
      dictate-status
    ] ++ lib.optionals (!config.services.dictation-whispercpp.enable) [
      # Only install Python env if whisper-cpp isn't also enabled
      pyEnvWhisper
    ];
  };
}
