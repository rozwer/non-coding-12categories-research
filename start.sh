#!/bin/bash
# 非コーディング12カテゴリ ダッシュボードシステム
# tmux 12セッション + ttyd 12インスタンス + HTTPサーバー

cd "$(dirname "$0")"
PROJECT_ROOT="$(pwd)"

HTTP_PORT=8070

# カテゴリ定義: bg fg cursor
declare -a BG=(
  "#faf7f0" "#0a0a0a" "#0d1b2a" "#0a0a0f"
  "#1a2744" "#faf5eb" "#1a1815" "#faf5ff"
  "#0f0f0f" "#f5f0e8" "#fff8e7" "#ffffff"
)
declare -a FG=(
  "#1a1a1a" "#00ff41" "#d4af37" "#e4e4e7"
  "#e4e4e7" "#2c2c2c" "#f5edd4" "#1a1a2e"
  "#e4e4e7" "#2c2c2c" "#2c2c2c" "#111111"
)
declare -a CURSOR=(
  "#c41e3a" "#00ff41" "#d4af37" "#ec4899"
  "#38bdf8" "#5b7a3e" "#d4af37" "#8b5cf6"
  "#ec4899" "#c49a6c" "#ff6b6b" "#e41e31"
)

PIDS=()

cleanup() {
  echo ""
  echo "Stopping all services..."
  # Kill all ttyd processes
  for pid in "${PIDS[@]}"; do
    kill "$pid" 2>/dev/null
  done
  # Kill HTTP server
  kill "$HTTP_PID" 2>/dev/null
  # Kill all tmux sessions
  tmux kill-server 2>/dev/null
  echo "All services stopped."
  exit 0
}
trap cleanup INT TERM EXIT

# 1. HTTPサーバー起動
echo "Starting HTTP server on port $HTTP_PORT..."
python3 -m http.server "$HTTP_PORT" &
HTTP_PID=$!

# 2. tmux 12セッション作成 + claude 起動
for i in $(seq 1 12); do
  NUM=$(printf "%02d" "$i")
  SESSION="cat-${NUM}"

  # セッション作成
  tmux new-session -d -s "$SESSION" -c "$PROJECT_ROOT"
  # claude を自動起動
  tmux send-keys -t "$SESSION" "claude"

  echo "  tmux session: $SESSION (claude started)"
done

# 3. ttyd 12インスタンス起動
for i in $(seq 1 12); do
  NUM=$(printf "%02d" "$i")
  IDX=$((i - 1))
  PORT=$((7700 + i))
  SESSION="cat-${NUM}"

  ttyd -p "$PORT" -W \
    -t fontSize=12 \
    -t "fontFamily='Menlo',monospace" \
    -t "theme={\"background\":\"${BG[$IDX]}\",\"foreground\":\"${FG[$IDX]}\",\"cursor\":\"${CURSOR[$IDX]}\"}" \
    tmux attach-session -t "$SESSION" &
  PIDS+=($!)

  echo "  ttyd: http://localhost:$PORT -> $SESSION"
done

sleep 1

# 4. ブラウザでポータルを開く
echo ""
echo "Opening portal: http://localhost:$HTTP_PORT/demos/README.html"
open "http://localhost:$HTTP_PORT/demos/README.html" 2>/dev/null || \
  xdg-open "http://localhost:$HTTP_PORT/demos/README.html" 2>/dev/null || \
  echo "Please open http://localhost:$HTTP_PORT/demos/README.html in your browser."

echo ""
echo "=========================================="
echo " All 12 categories running!"
echo " Portal:  http://localhost:$HTTP_PORT/demos/README.html"
echo " Terminals: http://localhost:7701 ~ 7712"
echo " Press Ctrl+C to stop all services."
echo "=========================================="
wait
