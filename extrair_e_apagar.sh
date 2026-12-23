#!/usr/bin/env bash
#
# Por: Jonas Santana
# Colaboração: Fernando Souza https://github.com/tuxslack / https://www.youtube.com/@fernandosuporte
# Data: 31/10/2025
# Licença: MIT
#
# Extrai arquivos compactados para uma pasta com o nome do arquivo
# e remove o original após extração, se desejado pelo usuário.
#

set -uo pipefail

# ----------------------------------------------------------------------------------------
# Variáveis globais
REMOVER="NAO"
DRY_RUN=0
SUCESSOS=0
ERROS=0
TIMEOUT_SEGUNDOS=8

# ----------------------------------------------------------------------------------------
# Uso / Ajuda
mostrar_ajuda() {
    cat <<EOF
Uso: $0 [opções] <arquivo1> <arquivo2> ...

Extrai arquivos compactados para uma pasta com o mesmo nome do arquivo
e, opcionalmente, remove o arquivo original após a extração.

Opções:
  -h, --help          Mostra esta ajuda e sai
  -n, --dry-run       Simula a execução sem extrair nem remover nada
  -r, --remover       Remove os arquivos originais após extração (sem perguntar)
  -k, --manter        Mantém os arquivos originais após extração (sem perguntar)
  -t, --timeout SEG   Tempo de espera para resposta no YAD (padrão: 15s)

Exemplos:
  $0 arquivo.zip outro.rar
  $0 --remover *.tar.gz
  $0 --dry-run arquivo.7z
EOF
}

# ----------------------------------------------------------------------------------------
# Parse de argumentos
arquivos=()
while [ $# -gt 0 ]; do
    case "$1" in
        -h|--help)
            mostrar_ajuda
            exit 0
            ;;
        -n|--dry-run)
            DRY_RUN=1
            shift
            ;;
        -r|--remover)
            REMOVER="SIM"
            shift
            ;;
        -k|--manter)
            REMOVER="NAO"
            shift
            ;;
        -t|--timeout)
            if [ -z "${2:-}" ]; then
                echo "❌ --timeout requer um valor em segundos"
                exit 1
            fi
            TIMEOUT_SEGUNDOS="$2"
            shift 2
            ;;
        --)
            shift
            while [ $# -gt 0 ]; do
                arquivos+=("$1")
                shift
            done
            ;;
        -*)
            echo "❌ Opção desconhecida: $1"
            mostrar_ajuda
            exit 1
            ;;
        *)
            arquivos+=("$1")
            shift
            ;;
    esac
done

if [ ${#arquivos[@]} -eq 0 ]; then
    echo "❌ Nenhum arquivo informado."
    mostrar_ajuda
    exit 1
fi

# Converter caminhos para absolutos no início.
# Isso evita quebrar a execução se houver múltiplos arquivos e o diretório
# de trabalho mudar entre iterações.
arquivos_absolutos=()
for arq in "${arquivos[@]}"; do
    if [ -e "$arq" ]; then
        arquivos_absolutos+=("$(cd "$(dirname "$arq")" 2>/dev/null && pwd)/$(basename "$arq")")
    else
        arquivos_absolutos+=("$arq") # mantém para reportar erro depois
    fi
done

# ----------------------------------------------------------------------------------------
# Pré-requisitos: interface gráfica
if ! command -v yad &>/dev/null; then
    notify-send "❌ Dependência ausente" "'yad' não está instalado. Instale com: sudo apt install -y yad" 2>/dev/null || true
    echo "❌ 'yad' não está instalado. Instale com: sudo apt install -y yad"
    exit 1
fi

if ! command -v notify-send &>/dev/null; then
    echo "❌ 'notify-send' não está instalado. Instale com: sudo apt install -y libnotify-bin"
    exit 1
fi

# ----------------------------------------------------------------------------------------
# Pergunta única (se não foi definido por flag)
if [ "$REMOVER" = "NAO" ] && [ "$DRY_RUN" -eq 0 ]; then
    yad --center \
        --title="Remover arquivos originais?" \
        --question \
        --text="Deseja remover os arquivos originais após a extração?\n\n(Será removido automaticamente em ${TIMEOUT_SEGUNDOS} segundos se não houver resposta)" \
        --buttons-layout=center \
        --button="Sim:0" --button="Não:1" \
        --timeout="$TIMEOUT_SEGUNDOS" \
        --timeout-indicator=bottom \
        --width="500" --height="150" \
        2>/dev/null || true

    codigo_saida=$?
    if [ "$codigo_saida" -eq 1 ]; then
        REMOVER="NAO"
    else
        REMOVER="SIM"
    fi
fi

# ----------------------------------------------------------------------------------------
# Verificar ferramentas de extração disponíveis
verificar_ferramentas() {
    local faltando=()
    for cmd in tar unzip 7z unrar cabextract bunzip2 gunzip unxz unzstd unlzma uncompress lz4; do
        if ! command -v "$cmd" &>/dev/null; then
            faltando+=("$cmd")
        fi
    done

    if [ ${#faltando[@]} -gt 0 ]; then
        echo "⚠️  Ferramentas de extração não encontradas: ${faltando[*]}"
        echo "    Instale com: sudo apt install -y p7zip-full unrar cabextract bzip2 gzip xz-utils zstd lzma lz4"
        notify-send "Aviso" "Algumas ferramentas de extração estão faltando. Alguns formatos podem não funcionar."
    fi
}
verificar_ferramentas

# ----------------------------------------------------------------------------------------
# Função: extrair um único arquivo
extrair_arquivo() {
    local arquivo="$1"
    local pasta_destino
    local nome_base
    local nome_sem_extensao
    local pasta_extraida
    local ext_match=""

    pasta_destino="$(dirname "$arquivo")"
    nome_base="$(basename "$arquivo")"

    # Remover extensões conhecidas (case-insensitive, mais longas primeiro)
    nome_sem_extensao="$nome_base"
    nome_lower="$(echo "$nome_base" | tr '[:upper:]' '[:lower:]')"

    for ext in ".tar.zst" ".tar.bz2" ".tar.gz" ".tar.xz" ".tbz2" ".tgz" ".tar" \
               ".zip" ".rar" ".7z" ".bz2" ".gz" ".xz" ".zst" ".lz4" ".lzma" ".Z" \
               ".cab" ".iso"; do
        if [[ "$nome_lower" == *$ext ]]; then
            nome_sem_extensao="${nome_base%$ext}"
            ext_match="$ext"
            break
        fi
    done

    # Se não encontrou extensão conhecida, usar nome completo
    if [ -z "$ext_match" ]; then
        nome_sem_extensao="$nome_base"
    fi

    pasta_extraida="$pasta_destino/$nome_sem_extensao"

    # Evitar sobrescrever pasta existente: adicionar sufixo (1), (2), ...
    local contador=1
    local pasta_final="$pasta_extraida"
    while [ -e "$pasta_final" ]; do
        pasta_final="$pasta_extraida ($contador)"
        contador=$((contador + 1))
    done
    pasta_extraida="$pasta_final"

    if [ "$DRY_RUN" -eq 1 ]; then
        echo "[DRY-RUN] Extrairia: $arquivo"
        echo "[DRY-RUN] Destino:   $pasta_extraida"
        if [ "$REMOVER" = "SIM" ]; then
            echo "[DRY-RUN] Removeria:   $arquivo"
        fi
        SUCESSOS=$((SUCESSOS + 1))
        return 0
    fi

    mkdir -p "$pasta_extraida" || {
        echo "❌ Falha ao criar pasta: $pasta_extraida"
        notify-send "Erro" "Falha ao criar pasta: $pasta_extraida"
        ERROS=$((ERROS + 1))
        return 1
    }

    echo "----------------------------------------"
    echo "Extraindo: $arquivo"
    echo "Destino:   $pasta_extraida"
    echo "----------------------------------------"

    notify-send "Extração iniciada" "$arquivo → $pasta_extraida"

    local status=0

    case "$arquivo" in
        *.tar.zst|*.TAR.ZST)  tar --zstd -xvf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tar.bz2|*.TAR.BZ2)  tar xvjf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tar.gz|*.TAR.GZ)    tar xvzf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tar.xz|*.TAR.XZ)    tar xvJf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tbz2|*.TBZ2)        tar xvjf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tgz|*.TGZ)          tar xvzf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.tar|*.TAR)          tar xvf "$arquivo" -C "$pasta_extraida" || status=$? ;;
        *.zip|*.ZIP)          unzip -o "$arquivo" -d "$pasta_extraida" || status=$? ;;
        *.rar|*.RAR)
            # Sem -ad: extrai direto para a pasta de destino (mais previsível)
            unrar x "$arquivo" "$pasta_extraida/" || status=$?
            ;;
        *.7z|*.7Z)            7z x "$arquivo" -o"$pasta_extraida" || status=$? ;;
        *.bz2|*.BZ2)
            cp "$arquivo" "$pasta_extraida/$nome_base" && bunzip2 "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.gz|*.GZ)
            cp "$arquivo" "$pasta_extraida/$nome_base" && gunzip "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.xz|*.XZ)
            cp "$arquivo" "$pasta_extraida/$nome_base" && unxz "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.zst|*.ZST)
            cp "$arquivo" "$pasta_extraida/$nome_base" && unzstd "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.lz4|*.LZ4)
            cp "$arquivo" "$pasta_extraida/$nome_base" && lz4 -d "$pasta_extraida/$nome_base" "${pasta_extraida}/${nome_sem_extensao}" || status=$?
            ;;
        *.lzma|*.LZMA)
            cp "$arquivo" "$pasta_extraida/$nome_base" && unlzma "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.Z)
            cp "$arquivo" "$pasta_extraida/$nome_base" && uncompress "$pasta_extraida/$nome_base" || status=$?
            ;;
        *.cab|*.CAB)
            cabextract -d "$pasta_extraida" "$arquivo" || status=$?
            ;;
        *.iso|*.ISO)
            7z x "$arquivo" -o"$pasta_extraida" || status=$?
            ;;
        *)
            echo "⚠️ Tipo de arquivo não suportado: $arquivo"
            notify-send "Aviso" "Tipo de arquivo não suportado: $arquivo"
            ERROS=$((ERROS + 1))
            return 1
            ;;
    esac

    # Se a extração falhou, NÃO remove o original e reporta erro
    if [ "$status" -ne 0 ]; then
        echo "❌ Falha na extração: $arquivo"
        notify-send "Erro" "Falha na extração: $arquivo"
        ERROS=$((ERROS + 1))
        return 1
    fi

    # Remove arquivo original somente se a extração teve sucesso e opção SIM
    if [ "$REMOVER" = "SIM" ]; then
        rm -f "$arquivo"
        echo "✅ Extraído e removido: $arquivo"
        notify-send "Arquivo removido" "$arquivo"
    else
        echo "🟡 Arquivo mantido: $arquivo"
        notify-send "Arquivo mantido" "$arquivo"
    fi

    SUCESSOS=$((SUCESSOS + 1))
    return 0
}

# ----------------------------------------------------------------------------------------
# Loop de extração (sem cd, usando caminhos absolutos)
for arquivo in "${arquivos_absolutos[@]}"; do
    if [ -f "$arquivo" ]; then
        extrair_arquivo "$arquivo"
    else
        echo "Arquivo não encontrado: $arquivo"
        notify-send "Aviso" "Arquivo não encontrado: $arquivo"
        ERROS=$((ERROS + 1))
    fi
done

# ----------------------------------------------------------------------------------------
# Resumo final
echo ""
echo "========================================"
echo "Resumo: $SUCESSOS sucesso(s), $ERROS erro(s)"
echo "========================================"

notify-send "Processo concluído" "$SUCESSOS arquivo(s) processado(s), $ERROS erro(s)."

if [ "$ERROS" -gt 0 ]; then
    exit 1
fi
exit 0
