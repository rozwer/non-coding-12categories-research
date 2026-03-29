#!/bin/bash
# 非コーディング12カテゴリ 全サービス停止スクリプト

echo "Stopping all services..."
pkill ttyd 2>/dev/null
pkill -f "http.server 8070" 2>/dev/null
tmux kill-server 2>/dev/null
echo "All services stopped."
