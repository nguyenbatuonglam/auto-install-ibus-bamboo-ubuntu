#!/usr/bin/env bash
# ==============================================================================
# Script: install-ibus-bamboo.sh
# Mô tả: Tự động cài đặt và cấu hình IBus Bamboo (bộ gõ Tiếng Việt) trên Ubuntu
# Tác giả: Antigravity
# Tương thích: Ubuntu 20.04 / 22.04 / 24.04 (GNOME)
# ==============================================================================

set -euo pipefail

# ──────────────────────────────────────────────
# Màu sắc cho output
# ──────────────────────────────────────────────
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m' # No Color (reset)

# ──────────────────────────────────────────────
# Hàm tiện ích
# ──────────────────────────────────────────────

# In tiêu đề bước
step() {
    echo -e "\n${BOLD}${BLUE}▸ $1${NC}"
}

# In thông báo thành công
ok() {
    echo -e "  ${GREEN}✔ $1${NC}"
}

# In cảnh báo
warn() {
    echo -e "  ${YELLOW}⚠ $1${NC}"
}

# In lỗi và thoát
die() {
    echo -e "\n${RED}✘ Lỗi: $1${NC}" >&2
    exit 1
}

# Kiểm tra lệnh có tồn tại không
has_cmd() {
    command -v "$1" &>/dev/null
}

# ──────────────────────────────────────────────
# Banner
# ──────────────────────────────────────────────
clear
echo -e "${BOLD}${CYAN}"
echo "╔══════════════════════════════════════════════════╗"
echo "║       IBus Bamboo - Trình cài đặt tự động        ║"
echo "║         Bộ gõ Tiếng Việt cho Linux/Ubuntu        ║"
echo "╚══════════════════════════════════════════════════╝"
echo -e "${NC}"

# ──────────────────────────────────────────────
# BƯỚC 0: Kiểm tra điều kiện hệ thống
# ──────────────────────────────────────────────
step "Kiểm tra hệ thống..."

# Kiểm tra chạy đúng user (không phải root)
if [[ "$EUID" -eq 0 ]]; then
    die "Không chạy script này bằng root/sudo. Hãy chạy bằng user thường."
fi

# Kiểm tra sudo có sẵn không
if ! has_cmd sudo; then
    die "Cần cài sudo trước khi chạy script này."
fi

# Kiểm tra Ubuntu
if ! grep -qi "ubuntu" /etc/os-release 2>/dev/null; then
    warn "Hệ điều hành không phải Ubuntu. Script có thể không hoạt động đúng."
else
    UBUNTU_VERSION=$(grep "^VERSION_ID=" /etc/os-release | cut -d'"' -f2)
    ok "Ubuntu $UBUNTU_VERSION được phát hiện"
fi

# Kiểm tra kết nối internet
if ! ping -c1 -W3 google.com &>/dev/null; then
    die "Không có kết nối internet. Hãy kiểm tra mạng và thử lại."
fi
ok "Kết nối internet OK"

# ──────────────────────────────────────────────
# BƯỚC 1: Cập nhật danh sách gói
# ──────────────────────────────────────────────
step "Cập nhật danh sách gói (apt update)..."
sudo apt update -qq 2>&1 | tail -1 || warn "apt update có cảnh báo nhưng tiếp tục..."
ok "Danh sách gói đã được cập nhật"

# ──────────────────────────────────────────────
# BƯỚC 2: Cài IBus core và các dependency cần thiết
# ──────────────────────────────────────────────
step "Cài đặt IBus core và dependency..."

IBUS_PACKAGES=(
    ibus
    ibus-gtk
    ibus-gtk3
    ibus-gtk4
    dconf-cli
    curl
    wget
    software-properties-common
)

sudo apt install -y "${IBUS_PACKAGES[@]}" -qq
ok "IBus core đã được cài: $(ibus version 2>/dev/null || echo 'OK')"

# ──────────────────────────────────────────────
# BƯỚC 3: Thêm PPA và cài ibus-bamboo
# ──────────────────────────────────────────────
step "Thêm PPA ibus-bamboo chính thức..."

# Kiểm tra xem PPA đã được thêm chưa
if ! grep -rq "bamboo-engine/ibus-bamboo" /etc/apt/sources.list.d/ 2>/dev/null; then
    sudo add-apt-repository -y ppa:bamboo-engine/ibus-bamboo -q
    sudo apt update -qq 2>&1 | tail -1 || true
    ok "PPA bamboo-engine đã được thêm"
else
    ok "PPA bamboo-engine đã tồn tại - bỏ qua"
fi

step "Cài đặt ibus-bamboo..."

# Gỡ bản cũ nếu có (để cài sạch)
if dpkg -l ibus-bamboo &>/dev/null 2>&1; then
    warn "Phát hiện ibus-bamboo cũ - đang gỡ để cài mới..."
    sudo apt remove -y ibus-bamboo -qq 2>&1 | tail -1 || true
fi

sudo apt install -y ibus-bamboo -qq
BAMBOO_VERSION=$(dpkg -l ibus-bamboo | grep "^ii" | awk '{print $3}')
ok "ibus-bamboo $BAMBOO_VERSION đã được cài thành công"

# ──────────────────────────────────────────────
# BƯỚC 4: Cấu hình biến môi trường trong ~/.profile
# ──────────────────────────────────────────────
step "Cấu hình biến môi trường IBus trong ~/.profile..."

PROFILE_FILE="$HOME/.profile"
IBUS_ENV_MARKER="# Cấu hình IBus Bamboo - Bộ gõ Tiếng Việt"

# Xoá cấu hình cũ nếu có (tránh trùng lặp)
if grep -q "$IBUS_ENV_MARKER" "$PROFILE_FILE" 2>/dev/null; then
    warn "Phát hiện cấu hình IBus cũ trong ~/.profile - đang xoá để viết lại..."
    # Xoá từ marker đến cuối block ibus
    sed -i "/$IBUS_ENV_MARKER/,/^fi$/d" "$PROFILE_FILE" 2>/dev/null || true
fi

# Thêm vào cuối file
cat >> "$PROFILE_FILE" << 'EOF'

# ========================================
# Cấu hình IBus Bamboo - Bộ gõ Tiếng Việt
# ========================================
export GTK_IM_MODULE=ibus
export QT_IM_MODULE=ibus
export XMODIFIERS=@im=ibus
export INPUT_METHOD=ibus

# Tự động khởi động IBus daemon nếu chưa chạy
if command -v ibus-daemon &>/dev/null; then
    ibus-daemon -drxR 2>/dev/null &
fi
EOF

ok "Biến môi trường đã được thêm vào ~/.profile"

# ──────────────────────────────────────────────
# BƯỚC 5: Đăng ký Bamboo là input source trong GNOME
# ──────────────────────────────────────────────
step "Đăng ký IBus Bamboo làm bộ gõ mặc định trong GNOME..."

# Kiểm tra GNOME có sẵn không
if has_cmd gsettings; then
    gsettings set org.gnome.desktop.input-sources sources "[('ibus', 'Bamboo'), ('xkb', 'us')]" 2>/dev/null \
        && ok "GNOME input sources: Bamboo + US keyboard đã được đặt" \
        || warn "Không thể cài gsettings - bạn cần thêm thủ công qua Settings → Keyboard"
else
    warn "gsettings không tìm thấy - bỏ qua bước GNOME input sources"
fi

# Preload engine trong IBus daemon
if has_cmd dconf; then
    dconf write /desktop/ibus/general/preload-engines "['bamboo']" 2>/dev/null || true
fi

# ──────────────────────────────────────────────
# BƯỚC 6: Tạo file Autostart để IBus tự khởi động
# ──────────────────────────────────────────────
step "Tạo file autostart IBus Bamboo..."

AUTOSTART_DIR="$HOME/.config/autostart"
AUTOSTART_FILE="$AUTOSTART_DIR/ibus-bamboo.desktop"

mkdir -p "$AUTOSTART_DIR"

cat > "$AUTOSTART_FILE" << 'EOF'
[Desktop Entry]
Type=Application
Name=IBus Bamboo
Exec=ibus-daemon -drxR
Hidden=false
NoDisplay=false
X-GNOME-Autostart-enabled=true
Comment=Khởi động IBus Bamboo bộ gõ Tiếng Việt cùng hệ thống
EOF

ok "Autostart file đã được tạo tại: $AUTOSTART_FILE"

# ──────────────────────────────────────────────
# BƯỚC 7: Ghi file config JSON (sửa lỗi duplicate khi click chuột)
# ──────────────────────────────────────────────
step "Áp dụng config tối ưu cho ibus-bamboo (sửa lỗi duplicate ký tự khi click chuột)..."

CONFIG_DIR="$HOME/.config/ibus-bamboo"
CONFIG_FILE="$CONFIG_DIR/ibus-bamboo.config.json"

mkdir -p "$CONFIG_DIR"

# DefaultInputMode = 3 = BackspaceForwardingIM
# Đổi từ Preedit (1) → ForwardKeyEvent I (3) để khắc phục lỗi duplicate
# khi người dùng click chuột trong lúc đang gõ dở từ.
#
# Bảng các mode:
#   1 = PreeditIM              → mặc định, bị lỗi duplicate khi click chuột
#   2 = SurroundingTextIM      → thử nếu mode 3 vẫn lỗi
#   3 = BackspaceForwardingIM  → ổn định nhất cho GNOME/X11 ✅
#   4 = ShiftLeftForwardingIM  → thay thế cho mode 3 nếu cần
#   5 = ForwardAsCommitIM      → thử khi mode 3/4 không ổn
#   6 = XTestFakeKeyEventIM    → dùng cho Wayland
cat > "$CONFIG_FILE" << 'EOF'
{
  "InputMethod": "Telex",
  "OutputCharset": "Unicode",
  "InputMethodDefinitions": {},
  "Flags": 0,
  "IBflags": 131682,
  "Shortcuts": [1, 126, 0, 0, 0, 0, 0, 0, 5, 117],
  "DefaultInputMode": 3,
  "InputModeMapping": {}
}
EOF

ok "Config đã được tạo với chế độ ForwardKeyEvent (sửa lỗi duplicate)"

# ──────────────────────────────────────────────
# BƯỚC 8: Khởi động lại IBus daemon
# ──────────────────────────────────────────────
step "Khởi động lại IBus daemon..."

pkill ibus-daemon 2>/dev/null || true
pkill ibus-engine-bamboo 2>/dev/null || true
sleep 1

# Nạp biến môi trường vừa thêm
export GTK_IM_MODULE=ibus
export QT_IM_MODULE=ibus
export XMODIFIERS=@im=ibus

# Khởi động lại
ibus-daemon -drxR &
sleep 2

# Kiểm tra IBus đang chạy
if pgrep -x ibus-daemon &>/dev/null; then
    ok "IBus daemon đang chạy: $(ibus version)"
else
    warn "IBus daemon chưa khởi động được - hãy đăng xuất và đăng nhập lại"
fi

# Kiểm tra Bamboo engine có nhận diện không
if ibus list-engine 2>/dev/null | grep -qi bamboo; then
    ok "Engine Bamboo đã được nhận diện"
else
    warn "Engine Bamboo chưa thấy - hãy đăng xuất và đăng nhập lại"
fi

# ──────────────────────────────────────────────
# HOÀN THÀNH
# ──────────────────────────────────────────────
echo -e "\n${BOLD}${GREEN}"
echo "╔══════════════════════════════════════════════════╗"
echo "║           ✅  Cài đặt hoàn tất thành công!       ║"
echo "╚══════════════════════════════════════════════════╝"
echo -e "${NC}"

echo -e "${BOLD}Hướng dẫn sử dụng:${NC}"
echo -e "  ${CYAN}➤${NC} ${BOLD}Đăng xuất và đăng nhập lại${NC} để áp dụng đầy đủ cài đặt"
echo -e "  ${CYAN}➤${NC} Phím tắt chuyển bộ gõ: ${BOLD}Super + Space${NC}"
echo -e "  ${CYAN}➤${NC} Bật/tắt tiếng Việt trong ứng dụng: ${BOLD}Shift + ~${NC}"
echo -e "  ${CYAN}➤${NC} Chế độ gõ mặc định: ${BOLD}Telex${NC} (ForwardKeyEvent - không bị duplicate)"
echo -e "  ${CYAN}➤${NC} Nếu 1 ứng dụng cụ thể bị lỗi, nhấn ${BOLD}Shift + ~${NC} để chọn mode phù hợp"
echo ""
echo -e "${YELLOW}Nếu vẫn gặp sự cố, hãy xem file config:${NC}"
echo -e "  ${BOLD}$CONFIG_FILE${NC}"
echo ""
