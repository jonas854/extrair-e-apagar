# extrair-e-apagar

Script Bash para extrair arquivos compactados dentro de uma pasta com o mesmo nome do arquivo e, após a extração **bem-sucedida**, apagar o arquivo original compactado.  
Ideal para evitar duplicar espaço entre o `.zip`/`.rar` e os arquivos extraídos.

## ✨ Características

- Extrai para uma pasta com o mesmo nome do arquivo (sem extensão)
- **Só apaga o original se a extração funcionar** (não perde dados se falhar)
- Pergunta gráfica (via YAD) se deseja remover os originais, com timeout configurável
- Notificações na área de trabalho (via `notify-send`)
- Simulação (`--dry-run`) para testar sem alterar nada
- Opções de linha de comando para usar sem interação (`--remover`, `--manter`)
- Suporte a muitos formatos compactados
- Integração com o menu de contexto do Thunar (XFCE) e uso direto pelo terminal

## 📦 Formatos suportados

zip, rar, 7z, tar, tar.gz, tar.xz, tar.bz2, tgz, tbz2, bz2, gz, Z, lz4, lzma, xz, zst, tar.zst, cab, iso.

> A detecção de extensão não diferencia maiúsculas de minúsculas (`.ZIP`, `.Tar.Gz` etc. funcionam).

---

## 🚀 Instalação

### Opção 1: Instalação automática (recomendada)

O `install.sh` instala as dependências, copia o script para `~/.local/bin/` (já no PATH na maioria das distros) e opcionalmente configura o Thunar.

```bash
git clone https://github.com/jonas854/extrair-e-apagar
cd extrair-e-apagar
chmod +x install.sh
./install.sh
```

### Opção 2: Instalação manual

```bash
git clone https://github.com/jonas854/extrair-e-apagar
cd extrair-e-apagar
chmod +x extrair_e_apagar.sh

# Copie para uma pasta no seu PATH (exemplo):
cp extrair_e_apagar.sh ~/.local/bin/extrair-e-apagar
chmod +x ~/.local/bin/extrair-e-apagar
```

### Dependências

O script precisa destes pacotes (instalados automaticamente pelo `install.sh`):

```bash
sudo apt install -y yad libnotify-bin p7zip-full unrar cabextract bzip2 gzip xz-utils zstd lzma lz4
```

---

## 💻 Uso pelo terminal

```bash
# Extrai um ou mais arquivos (pergunta se deve remover os originais)
extrair-e-apagar arquivo.zip outro.rar

# Extrai e remove os originais sem perguntar
extrair-e-apagar --remover *.tar.gz

# Extrai e mantém os originais sem perguntar
extrair-e-apagar --manter arquivo.7z

# Simula a execução (não extrai nem remove nada)
extrair-e-apagar --dry-run arquivo.zip

# Altera o tempo de espera da pergunta YAD (padrão: 15 segundos)
extrair-e-apagar --timeout 30 arquivo.zip

# Ajuda
extrair-e-apagar --help
```

---

## 🧩 Integração com o Thunar (XFCE)

Você pode adicionar o script ao menu de contexto do Thunar (botão direito → "Extrair e apagar").

1. Abra o Thunar e vá em **Editar → Configurar ações personalizadas...**
2. Clique em **+** para adicionar uma nova ação.
3. Preencha:

   - **Nome:** Extrair e apagar
   - **Descrição:** Extrai o arquivo em uma pasta e apaga o original (se bem-sucedido)
   - **Comando:**

     ```bash
     extrair-e-apagar %F
     ```

     *(Se não copiou para `~/.local/bin/`, use o caminho completo, ex: `/home/seuusuario/.local/bin/extrair-e-apagar %F`)*

4. Na aba **Condições de aparência**, marque **Arquivos de áudio**, **Imagens**, **Outros arquivos** e **Texto simples** (ou somente **Arquivos**, dependendo da versão), e adicione os padrões:

   ```text
   *.zip;*.rar;*.7z;*.tar;*.tar.gz;*.tar.xz;*.tar.bz2;*.tgz;*.tbz2;*.bz2;*.gz;*.Z;*.lz4;*.lzma;*.xz;*.zst;*.tar.zst;*.cab;*.iso
   ```

5. Clique em **OK** para salvar.

Agora, no Thunar, clique com o botão direito em um arquivo compactado e escolha **Ações personalizadas → Extrair e apagar**.

---

## ⏱️ Confirmação com YAD e timeout

O script utiliza YAD para perguntar uma única vez se os arquivos originais devem ser apagados após a extração.

- Se clicar **Sim**, os arquivos são removidos após a extração.
- Se clicar **Não**, os arquivos permanecem no disco.
- Caso não haja resposta em **8 segundos** (timeout padrão), o script considera **Não** como padrão e mantém os arquivos.

Essa abordagem evita exclusão acidental de arquivos importantes. Você pode ajustar o tempo com a opção `--timeout SEGUNDOS`.

---

## 🖼️ Exemplos de configuração no Thunar

![Configuração 1](thunar1.png)
![Configuração 2](thunar2.png)

---

## 🛡️ Segurança

- O script **não apaga** o arquivo original se a extração falhar.
- Caminhos são convertidos para absolutos antes de processar, evitando problemas com múltiplos arquivos.
- Se uma pasta de destino já existir, o script cria uma com sufixo `(1)`, `(2)`, etc., para não sobrescrever nada.
- O script sai com código `1` se houver qualquer erro, permitindo uso em outros scripts de automação.

---

## 🤝 Contribuição

Pull requests são bem-vindos. Para sugestões, abra uma issue no GitHub.

---

## 💬 Créditos

Criado por **Jonas S.**  
Colaboração: Fernando Souza (https://github.com/tuxslack / https://www.youtube.com/@fernandosuporte)

---

## 📄 Licença

MIT License — veja o arquivo [LICENSE](LICENSE).
