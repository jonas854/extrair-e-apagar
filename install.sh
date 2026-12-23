#!/usr/bin/env bash
#
# install.sh - Instalação automatizada do extrair-e-apagar
#
# Instala dependências, copia o script para ~/.local/bin/ e
# opcionalmente configura a ação personalizada do Thunar.
#

set -uo pipefail

SCRIPT_SRC="extrair_e_apagar.sh"
SCRIPT_NAME="extrair-e-apagar"
INSTALL_DIR="$HOME/.local/bin"
DESKTOP_ACTION_DIR="$HOME/.config/Thunar/actions"  # usado como referência, não obrigatório

echo "========================================"
echo "  Instalação: extrair-e-apagar"
echo "========================================"
echo ""

# ----------------------------------------------------------------------------------------
# Detectar gerenciador de pacotes
if command -v apt &>/dev/null; then
    PKG_MGR="apt"
    SUDO_CMD="sudo"
elif command -v dnf &>/dev/null; then
    PKG_MGR="dnf"
    SUDO_CMD="sudo"
elif command -v pacman &>/dev/null; then
    PKG_MGR="pacman"
    SUDO_CMD="sudo"
else
    echo "❌ Gerenciador de pacotes não suportado (apt, dnf ou pacman)."
    echo "    Instale as dependências manualmente e rode o script após copiá-lo para $INSTALL_DIR"
    exit 1
fi

# ----------------------------------------------------------------------------------------
# Instalar dependências
echo "📦 Instalando dependências..."

if [ "$PKG_MGR" = "apt" ]; then
    $SUDO_CMD apt update -y
    $SUDO_CMD apt install -y yad libnotify-bin p7zip-full unrar cabextract bzip2 gzip xz-utils zstd lzma lz4
elif [ "$PKG_MGR" = "dnf" ]; then
    $SUDO_CMD dnf install -y yad libnotify p7zip p7zip-plugins unrar cabextract bzip2 gzip xz zstd lzma lz4
elif [ "$PKG_MGR" = "pacman" ]; then
    $SUDO_CMD pacman -Syu --needed --noconfirm yad libnotify p7zip unrar cabextract bzip2 gzip xz zstd lzma lz4
fi

if [ $? -ne 0 ]; then
    echo "❌ Falha ao instalar dependências."
    exit 1
fi

echo "✅ Dependências instaladas."
echo ""

# ----------------------------------------------------------------------------------------
# Criar diretório de destino
mkdir -p "$INSTALL_DIR"

# ----------------------------------------------------------------------------------------
# Copiar script
if [ ! -f "$SCRIPT_SRC" ]; then
    echo "❌ Arquivo '$SCRIPT_SRC' não encontrado. Rode este instalador dentro da pasta do repositório."
    exit 1
fi

cp "$SCRIPT_SRC" "$INSTALL_DIR/$SCRIPT_NAME"
chmod +x "$INSTALL_DIR/$SCRIPT_NAME"

echo "✅ Script copiado para: $INSTALL_DIR/$SCRIPT_NAME"
echo ""

# ----------------------------------------------------------------------------------------
# Verificar se ~/.local/bin está no PATH
if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
    echo "⚠️  $INSTALL_DIR não está no seu PATH atual."
    echo "    Adicione a linha abaixo ao seu ~/.bashrc ou ~/.zshrc:"
    echo ""
    echo "    export PATH=\"\$HOME/.local/bin:\$PATH\""
    echo ""
    echo "    Depois rode: source ~/.bashrc  (ou reinicie o terminal)"
    echo ""
fi

# ----------------------------------------------------------------------------------------
# Perguntar se quer configurar Thunar
configurar_thunar=0
if command -v thunar &>/dev/null || [ -d "$HOME/.config/Thunar" ]; then
    read -p "Deseja configurar a ação personalizada do Thunar agora? (s/N): " resposta_thunar
    if [[ "$resposta_thunar" =~ ^[sS]$ ]]; then
        configurar_thunar=1
    fi
fi

if [ "$configurar_thunar" -eq 1 ]; then
    echo ""
    echo "🧩 Configurando Thunar..."

    ACTIONS_FILE="$HOME/.config/Thunar/uca.xml"
    mkdir -p "$(dirname "$ACTIONS_FILE")"

    # Monta o XML da ação personalizada
    ACTION_XML=$(cat <<XMLEOF
<action>
    <icon>archive</icon>
    <name>Extrair e apagar</name>
    <description>Extrai o arquivo em uma pasta e apaga o original (se bem-sucedido)</description>
    <unique-id>extrair-e-apagar-$(date +%s)</unique-id>
    <command>$INSTALL_DIR/$SCRIPT_NAME %F</command>
    <patterns>*.zip;*.rar;*.7z;*.tar;*.tar.gz;*.tar.xz;*.tar.bz2;*.tgz;*.tbz2;*.bz2;*.gz;*.Z;*.lz4;*.lzma;*.xz;*.zst;*.tar.zst;*.cab;*.iso</patterns>
    <directories/>
    <audio-files/>
    <image-files/>
    <other-files/>
    <text-files/>
    <video-files/>
</action>
XMLEOF
    )

    # Se já existe uca.xml, tenta inserir antes da tag de fechamento </actions>
    if [ -f "$ACTIONS_FILE" ]; then
        # Faz backup
        cp "$ACTIONS_FILE" "${ACTIONS_FILE}.bak.$(date +%s)"
        # Remove a tag de fechamento, insere a ação e fecha novamente
        sed -i '$ d' "$ACTIONS_FILE"
        echo "$ACTION_XML" >> "$ACTIONS_FILE"
        echo "</actions>" >> "$ACTIONS_FILE"
    else
        cat > "$ACTIONS_FILE" <<XMLEOF2
<?xml version="1.0" encoding="UTF-8"?>
<actions>
$ACTION_XML
</actions>
XMLEOF2
    fi

    echo "✅ Ação personalizada adicionada ao Thunar."
    echo "    Reinicie o Thunar para aparecer no menu de contexto."
    echo ""
fi

# ----------------------------------------------------------------------------------------
echo "========================================"
echo "  Instalação concluída!"
echo "========================================"
echo ""
echo "Agora você pode usar:"
echo "  $SCRIPT_NAME arquivo.zip"
echo "  $SCRIPT_NAME --remover *.tar.gz"
echo "  $SCRIPT_NAME --help"
echo ""
