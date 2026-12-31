#!/usr/bin/env bash
# 一键回归：体检/发布前的全套零消耗检查（不动上游、不花一分钱）。
# 用法：bash scripts/verify.sh          # 全量
#       bash scripts/verify.sh --fast   # 跳过 vitest（最快路径）
set -e
# 关键：管道任一段非零都要算失败。旧版 `pytest | tail -1` 在没开 pipefail 时
# 退出码取自 tail（恒为 0），后端测试全红也会显示通过。
set -o pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
FAILED=0

step() { echo ""; echo "==== $1 ===="; }

# 优先用本地 node_modules 里的可执行文件，省掉 npx 解析开销与网络查询
BIN="$ROOT/frontend/node_modules/.bin"
run_bin() { # $1=工具名，其余为参数
  local tool="$1"; shift
  if [ -x "$BIN/$tool" ]; then "$BIN/$tool" "$@"
  elif [ -x "$BIN/$tool.cmd" ]; then "$BIN/$tool.cmd" "$@"
  else npx --no-install "$tool" "$@"; fi
}

step "后端 pytest"
cd "$ROOT/backend"
# 清掉可能存在于系统环境变量里的上游 key，确保测试不触发真实调用
if ANTHROPIC_AUTH_TOKEN= ANTHROPIC_BASE_URL= ../.venv/Scripts/python.exe -m pytest 2>&1 | tail -n 5; then
  :
else
  echo "pytest 失败"; FAILED=1
fi

step "前端 tsc"
cd "$ROOT/frontend"
if run_bin tsc --noEmit; then echo "tsc 通过"; else echo "tsc 失败"; FAILED=1; fi

step "前端 vitest"
if [ "$1" != "--fast" ]; then
  if run_bin vitest run 2>&1 | tail -n 6; then echo "vitest 通过"; else echo "vitest 失败"; FAILED=1; fi
else
  echo "（--fast 跳过）"
fi

step "前端 build"
if run_bin vite build 2>&1 | tail -n 3; then echo "build 通过"; else echo "build 失败"; FAILED=1; fi

step "后端健康探针（后端在跑时）"
if curl -s --noproxy '*' -m 3 http://127.0.0.1:8010/api/health 2>/dev/null | grep -q '"ok":true'; then
  echo "健康探针通过"
else
  echo "后端未运行（可选检查，跳过不算失败）"
fi

echo ""
if [ "$FAILED" = "0" ]; then echo "全部通过"; else echo "存在失败项"; exit 1; fi
