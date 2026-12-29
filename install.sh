#!/usr/bin/env bash
# ColdCode One-Line Installer for Unix (Linux & macOS)
#
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/vtswcbyy/coldcode-release/main/install.sh | bash
#
# Environment variables:
#   COLDCODE_VERSION   - Specific version to install (e.g. "v1.0.0" or "latest", default: "latest")
#   COLDCODE_REPO      - GitHub repository owner/name (default: "vtswcbyy/coldcode-release")
#   COLDCODE_BIN_DIR   - Directory where binary will be installed (default: "$HOME/.coldcode/bin")
#   COLDCODE_LOCALE    - Optional UI locale override ("en-US" or "zh-CN"; default: auto-detect, fallback en-US)

set -euo pipefail

COLDCODE_REPO="${COLDCODE_REPO:-vtswcbyy/coldcode-release}"
COLDCODE_VERSION="${COLDCODE_VERSION:-latest}"
COLDCODE_BIN_DIR="${COLDCODE_BIN_DIR:-$HOME/.coldcode/bin}"

# Detect UI locale: default to English unless an explicit Chinese locale is configured.
detect_is_zh() {
  local candidate=""
  for val in "${COLDCODE_LOCALE:-}" "${LC_ALL:-}" "${LC_MESSAGES:-}" "${LANG:-}" "${LANGUAGE:-}"; do
    if [ -n "$val" ]; then
      candidate="$(printf '%s' "$val" | tr '[:upper:]' '[:lower:]')"
      case "$candidate" in
        c|c.*|c_*|posix|posix.*)
          continue
          ;;
        zh*|*zh-cn*|*zh_cn*|*chinese*)
          return 0
          ;;
        *)
          return 1
          ;;
      esac
    fi
  done
  return 1
}

IS_ZH=0
if detect_is_zh; then
  IS_ZH=1
fi

msg() {
  local en="$1"
  local zh="$2"
  if [ "$IS_ZH" -eq 1 ]; then
    printf '%s\n' "$zh"
  else
    printf '%s\n' "$en"
  fi
}

msg_err() {
  local en="$1"
  local zh="$2"
  if [ "$IS_ZH" -eq 1 ]; then
    printf '%s\n' "$zh" >&2
  else
    printf '%s\n' "$en" >&2
  fi
}

# 1. Detect host OS and CPU architecture
OS="$(uname -s)"
ARCH="$(uname -m)"

case "$OS" in
  Linux)
    case "$ARCH" in
      x86_64|amd64)
        TARGET="x86_64-unknown-linux-musl"
        ;;
      *)
        msg_err \
          "[ColdCode] Error: Unsupported Linux architecture: $ARCH" \
          "[ColdCode] 错误: 暂不支持当前 Linux 架构: $ARCH"
        msg_err \
          "[ColdCode] Only x86_64 is currently supported on Linux." \
          "[ColdCode] 目前 Linux 仅支持 x86_64 架构。"
        exit 1
        ;;
    esac
    ;;
  Darwin)
    case "$ARCH" in
      arm64|aarch64)
        TARGET="aarch64-apple-darwin"
        ;;
      *)
        msg_err \
          "[ColdCode] Error: Unsupported macOS architecture: $ARCH" \
          "[ColdCode] 错误: 暂不支持当前 macOS 架构: $ARCH"
        msg_err \
          "[ColdCode] Only arm64 (Apple Silicon) is currently supported on macOS." \
          "[ColdCode] 目前 macOS 仅支持 arm64 (Apple Silicon) 架构。"
        exit 1
        ;;
    esac
    ;;
  *)
    msg_err \
      "[ColdCode] Error: Unsupported operating system: $OS" \
      "[ColdCode] 错误: 暂不支持当前操作系统: $OS"
    msg_err \
      "[ColdCode] This Unix installer supports Linux and macOS only. On Windows, use install.ps1." \
      "[ColdCode] Unix 安装脚本仅支持 Linux 与 macOS。Windows 用户请使用 install.ps1。"
    exit 1
    ;;
esac

ARCHIVE_NAME="coldcode-${TARGET}.tar.gz"

# 2. Construct download URL
if [ "$COLDCODE_VERSION" = "latest" ]; then
  BASE_URL="https://github.com/${COLDCODE_REPO}/releases/latest/download"
else
  case "$COLDCODE_VERSION" in
    v*) TAG="$COLDCODE_VERSION" ;;
    *)  TAG="v$COLDCODE_VERSION" ;;
  esac
  BASE_URL="https://github.com/${COLDCODE_REPO}/releases/download/${TAG}"
fi
DOWNLOAD_URL="${BASE_URL}/${ARCHIVE_NAME}"
CHECKSUMS_URL="${BASE_URL}/SHA256SUMS.txt"

# 3. Download helper with timeout and retries
download_file() {
  local url="$1"
  local dest="$2"
  local max_retries=3
  local retry=0
  local success=0

  msg \
    "[ColdCode] Downloading from GitHub Release: $url" \
    "[ColdCode] 正在从 GitHub Release 下载: $url"

  while [ $retry -lt $max_retries ]; do
    retry=$((retry + 1))
    if command -v curl >/dev/null 2>&1; then
      if curl --proto '=https' --tlsv1.2 -fSL --connect-timeout 15 --retry 2 "$url" -o "$dest"; then
        success=1
        break
      fi
    elif command -v wget >/dev/null 2>&1; then
      if wget --tries=2 --timeout=15 -qO "$dest" "$url"; then
        success=1
        break
      fi
    else
      msg_err \
        "[ColdCode] Error: Neither curl nor wget was found. Please install one first." \
        "[ColdCode] 错误: 未检测到 curl 或 wget 工具，请先安装其中之一。"
      exit 1
    fi

    msg_err \
      "[ColdCode] Warning: Download failed or timed out. Retrying ($retry/$max_retries)..." \
      "[ColdCode] 警告: 下载失败或网络超时，正在进行第 $retry 次重试 ($retry/$max_retries)..."
    sleep 2
  done

  if [ $success -ne 1 ]; then
    msg_err \
      "[ColdCode] Error: Download failed after $max_retries attempts!" \
      "[ColdCode] 错误: 经过 $max_retries 次尝试后下载失败！"
    msg_err \
      "[ColdCode] Hint: Check your network connection, GitHub reachability, or proxy settings." \
      "[ColdCode] 提示: 请检查网络连接、GitHub 访问可用性或代理配置。"
    msg_err \
      "[ColdCode] You can also manually download and extract to $COLDCODE_BIN_DIR:" \
      "[ColdCode] 您也可以手动访问以下地址下载并解压至 $COLDCODE_BIN_DIR:"
    echo "           $url" >&2
    exit 1
  fi
}

# 4. Download and extract into a temp directory
TMP_DIR="$(mktemp -d 2>/dev/null || mktemp -d -t 'coldcode-install')"
cleanup() {
  rm -rf "$TMP_DIR"
}
trap cleanup EXIT

ARCHIVE_PATH="$TMP_DIR/$ARCHIVE_NAME"
CHECKSUMS_PATH="$TMP_DIR/SHA256SUMS.txt"
download_file "$DOWNLOAD_URL" "$ARCHIVE_PATH"
download_file "$CHECKSUMS_URL" "$CHECKSUMS_PATH"

verify_sha256() {
  local archive_path="$1"
  local archive_name="$2"
  local checksums_path="$3"
  local expected_hash=""
  local actual_hash=""

  expected_hash="$(awk -v name="$archive_name" '{ sub(/\r$/, "", $2); f = $2; sub(/^\*/, "", f); sub(/^.*\//, "", f); if (f == name) { print tolower($1); exit } }' "$checksums_path")"
  if [ -z "$expected_hash" ]; then
    msg_err \
      "[ColdCode] Error: Checksum entry for $archive_name not found in SHA256SUMS.txt!" \
      "[ColdCode] 错误: 在 SHA256SUMS.txt 中未找到 $archive_name 的校验条目！"
    exit 1
  fi

  if command -v sha256sum >/dev/null 2>&1; then
    actual_hash="$(sha256sum "$archive_path" | awk '{ print tolower($1) }')"
  elif command -v shasum >/dev/null 2>&1; then
    actual_hash="$(shasum -a 256 "$archive_path" | awk '{ print tolower($1) }')"
  else
    msg_err \
      "[ColdCode] Error: Neither sha256sum nor shasum was found to verify SHA256SUMS.txt!" \
      "[ColdCode] 错误: 未检测到 sha256sum 或 shasum 工具，无法执行 SHA-256 校验！"
    exit 1
  fi

  if [ "$actual_hash" != "$expected_hash" ]; then
    msg_err \
      "[ColdCode] Error: SHA-256 checksum mismatch for $archive_name! Expected: $expected_hash, Got: $actual_hash" \
      "[ColdCode] 错误: $archive_name 的 SHA-256 校验不匹配！期望: $expected_hash，实际: $actual_hash"
    exit 1
  fi

  msg \
    "[ColdCode] SHA-256 checksum verified for $archive_name." \
    "[ColdCode] $archive_name 的 SHA-256 校验通过。"
}

verify_sha256 "$ARCHIVE_PATH" "$ARCHIVE_NAME" "$CHECKSUMS_PATH"

msg \
  "[ColdCode] Extracting binary archive..." \
  "[ColdCode] 正在解压二进制产物..."
tar -xzf "$ARCHIVE_PATH" -C "$TMP_DIR"

if [ ! -f "$TMP_DIR/coldcode" ]; then
  msg_err \
    "[ColdCode] Error: coldcode binary not found inside archive!" \
    "[ColdCode] 错误: 归档包中未找到 coldcode 二进制文件！"
  exit 1
fi

mkdir -p "$COLDCODE_BIN_DIR"
chmod +x "$TMP_DIR/coldcode"
cp -f "$TMP_DIR/coldcode" "$COLDCODE_BIN_DIR/coldcode"
msg \
  "[ColdCode] Successfully installed to: $COLDCODE_BIN_DIR/coldcode" \
  "[ColdCode] 已成功安装至: $COLDCODE_BIN_DIR/coldcode"

# 5. Check and idempotently configure PATH
update_path() {
  local bin_dir="$1"
  case ":$PATH:" in
    *":$bin_dir:"*)
      msg \
        "[ColdCode] PATH already contains $bin_dir; no changes needed." \
        "[ColdCode] PATH 环境变量已包含 $bin_dir，无需重复配置。"
      return 0
      ;;
  esac

  local export_line="export PATH=\"\$HOME/.coldcode/bin:\$PATH\""
  local target_rc=""

  if [ -n "${SHELL:-}" ]; then
    case "$SHELL" in
      */zsh)
        [ -f "$HOME/.zshrc" ] && target_rc="$HOME/.zshrc"
        ;;
      */bash)
        if [ -f "$HOME/.bashrc" ]; then
          target_rc="$HOME/.bashrc"
        elif [ -f "$HOME/.bash_profile" ]; then
          target_rc="$HOME/.bash_profile"
        fi
        ;;
    esac
  fi

  if [ -z "$target_rc" ]; then
    for candidate in "$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.profile"; do
      if [ -f "$candidate" ]; then
        target_rc="$candidate"
        break
      fi
    done
  fi

  if [ -z "$target_rc" ]; then
    target_rc="$HOME/.profile"
    touch "$target_rc"
  fi

  if ! grep -q "coldcode/bin" "$target_rc" 2>/dev/null; then
    {
      echo ""
      echo "# ColdCode CLI PATH"
      echo "$export_line"
    } >> "$target_rc"
    msg \
      "[ColdCode] Appended PATH configuration to: $target_rc" \
      "[ColdCode] 已自动将 PATH 配置追加至: $target_rc"
  else
    msg \
      "[ColdCode] ColdCode PATH entry already exists in $target_rc." \
      "[ColdCode] 配置文件 $target_rc 中已存在 ColdCode PATH 配置。"
  fi

  export PATH="$bin_dir:$PATH"
}

update_path "$COLDCODE_BIN_DIR"

# 6. Run coldcode setup to initialize environment
msg \
  "[ColdCode] Running environment setup (coldcode setup)..." \
  "[ColdCode] 正在执行初始化环境配置 (coldcode setup)..."
if "$COLDCODE_BIN_DIR/coldcode" setup; then
  msg \
    "[ColdCode] Installation and environment setup completed successfully!" \
    "[ColdCode] 安装与环境初始化成功完成！"
  msg \
    "[ColdCode] Restart your terminal or run 'source ~/.bashrc' (or ~/.zshrc) to apply PATH changes." \
    "[ColdCode] 请重启终端或运行 'source ~/.bashrc' (或 ~/.zshrc) 使得环境变量立即生效。"
else
  msg_err \
    "[ColdCode] Warning: 'coldcode setup' exited with non-zero status. Run '$COLDCODE_BIN_DIR/coldcode setup' manually to check your environment." \
    "[ColdCode] 警告: 'coldcode setup' 引导遇到非零退出码，请手动运行 '$COLDCODE_BIN_DIR/coldcode setup' 检查环境。"
fi
