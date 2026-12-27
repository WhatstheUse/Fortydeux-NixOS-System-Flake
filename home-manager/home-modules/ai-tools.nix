{ config, pkgs, inputs, username, ... }:

{
  imports = [
    ./oatmeal.nix
  ];

  home.packages = (with pkgs; [
    aichat #LLMs in the command line with repl, sessions, etc. 
    # alpaca #GTK4 app for Ollama and local LLM interaction
    appflowy #An open-source alternative to Notion - now with AI drafting features
    # code-cursor #AI-powered code editor built on vscode
    codex #OpenAI lightweight coding agent that runs in terminal
    claude-code #Agentic coding tool for terminal and codebase
    herdr-core # Persistent terminal and coding agent backend for Herdr
    herdr-desktop # Desktop app for persistent terminals and coding agents
    opencode #AI coding agent built for the terminal
    tenere #Rust-based TUI for interacting with AI LLMs
    warp-terminal #Modern rust-based AI-enabled terminal       
    # windsurf #Agentic IDE powered by AI Flow paradigm
    # zed-editor #Modern text editor with AI built in 
  ]);

  programs = {
    fabric-ai.enable = true;
    herdr.enable = true;
  };
}
