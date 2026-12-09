alias cdp="cd ~/Projects"
alias c="clear"
alias cd..="cd .."

# Copy this repo's dotfiles into $HOME.
alias dotsync='~/Projects/dotfiles/sync.sh'

# tmux
alias tl="tmux list-sessions"            # list sessions
alias ta="tmux attach -t"                # attach: ta <name>
alias tn="tmux new -s"                   # new named session: tn <name>
alias tk="tmux kill-session -t"          # kill: tk <name>
alias tka="tmux kill-server"             # kill all sessions
# Attach to last session, or start one if none exist.
tt() { tmux attach || tmux new -s main; }

claude() { command claude --effort max "$@"; }

# Run Claude with max effort on the latest Opus model.
alias cmax="claude --model opus --effort max"

# Open Claude in a new git worktree with a tmux session.
# Usage: ccw <worktree-name> [extra claude flags]
ccw() { claude --tmux=classic --worktree "$@"; }

# C++ sanitizer build+run helpers. ASan/UBSan/TSan work on both OSes. MSan does
# not: unsupported on mac; on el10 it false-positives in libstdc++ (no
# instrumented libc++) -- use valgrind's memcheck there for uninitialized reads.
# usage: asan foo.cpp   (builds with ASan+UBSan, then runs ./a.out)
asan() { clang++ -std=c++20 -g -fsanitize=address,undefined -fno-omit-frame-pointer "$@" && ./a.out; }
tsan() { clang++ -std=c++20 -g -fsanitize=thread -fno-omit-frame-pointer "$@" && ./a.out; }

if [[ $OS == mac ]]; then
  # Homebrew llvm is keg-only: expose clang-tidy/scan-build without shadowing
  # system clang on PATH. (dnf puts them on PATH, so linux needs no aliases.)
  alias clang-tidy="/opt/homebrew/opt/llvm/bin/clang-tidy"
  alias scan-build="/opt/homebrew/opt/llvm/bin/scan-build"
  # Leak check with Apple's tool (LeakSanitizer is unavailable on macOS).
  # usage: memcheck ./a.out [args]
  memcheck() { MallocStackLogging=1 leaks --atExit -- "$@"; }
else
  # Leak/error check via valgrind (replaces Apple's `leaks`).
  # usage: memcheck ./a.out [args]
  memcheck() { valgrind --leak-check=full --show-leak-kinds=all "$@"; }

  agy-project() {
    podman run --rm -it \
      --userns=keep-id \
      --net=host \
      -v "$PWD:$PWD:Z" \
      -w "$PWD" \
      -v "$HOME/.gemini:$HOME/.gemini:Z" \
      -v "$HOME/.gitconfig:$HOME/.gitconfig:ro" \
      -v "$HOME/.local/bin/agy:/usr/local/bin/agy:ro" \
      localhost/agy-dev:latest \
      agy --dangerously-skip-permissions --mode accept-edits "$@"
  }
fi
