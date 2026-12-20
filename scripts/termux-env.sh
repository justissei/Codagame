# Termux only. Use with: source scripts/termux-env.sh
# Sets PATH and an LD_PRELOAD shim so Jest's native resolver works on Termux.
# Without it, jest fails with "Preset not found" (missing __emutls_get_address).

if [ -z "${PREFIX:-}" ]; then
  echo "scripts/termux-env.sh cuma untuk Termux (PREFIX tidak ada)."
  return 1 2>/dev/null || exit 1
fi

export PATH="$PREFIX/bin:$PATH"

_emutls="$HOME/.local/lib/libemutls.so"
if [ ! -f "$_emutls" ]; then
  if ! command -v clang >/dev/null 2>&1; then
    echo "clang belum ada. Pasang dulu: pkg install clang, lalu jalankan lagi."
    unset _emutls
    return 1 2>/dev/null || exit 1
  fi
  mkdir -p "$HOME/.local/lib"
  clang -shared -o "$_emutls" -Wl,--whole-archive "$(clang --print-libgcc-file-name)" -Wl,--no-whole-archive \
    || { echo "Gagal membuat $_emutls"; unset _emutls; return 1 2>/dev/null || exit 1; }
fi

export LD_PRELOAD="$PREFIX/lib/libtermux-exec-ld-preload.so $_emutls"
unset _emutls
