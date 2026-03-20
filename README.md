# Delphi Code Formatter

> ⚠️ **Aviso:** Este projeto está atualmente em versão **BETA**. Algumas funcionalidades podem estar instáveis ou sujeitas a alterações.

Ferramenta de formatação de código-fonte Delphi com duas formas de uso: um **executável de linha de comando** (`Formatter.exe`) e um **plugin para a IDE** (`FormatterIDEPlugin.bpl`). Ambos compartilham o mesmo motor de formatação e o mesmo arquivo de configuração (`Formatter.config`).

---

## Componentes

| Componente | Descrição |
|---|---|
| `Formatter.exe` | Executável CLI para formatar arquivos e diretórios, com interface gráfica de configuração embutida |
| `FormatterIDEPlugin.bpl` | Plugin OTA instalável na IDE do Delphi, adiciona o atalho `Ctrl+Alt+F` para formatar o arquivo aberto |
| `Formatter.config` | Arquivo JSON com todas as regras de formatação, compartilhado entre os dois componentes |

---

## Instalação

### Executável CLI

Copie `Formatter.exe` e `Formatter.config` para o mesmo diretório. Não é necessária instalação adicional.

### Plugin da IDE

1. Abra o projeto `FormatterIDEPlugin.dpk` no Delphi
2. Clique em **Compile** e depois em **Install**
3. Certifique-se de que o `Formatter.config` está no mesmo diretório do arquivo `.bpl` gerado

---

## Uso — Linha de Comando

```
Formatter.exe <arquivo>           Formata um único arquivo (.pas, .dpr, .inc)
Formatter.exe <diretório>         Formata todos os .pas/.dpr/.inc no diretório
Formatter.exe /config             Abre a interface gráfica de configuração
Formatter.exe <diretório> /config Abre a configuração e, ao fechar, formata o diretório
```

### Exemplos

```bash
# Formatar um único arquivo
Formatter.exe C:\Projetos\MeuApp\src\uUser.pas

# Formatar todos os arquivos de um projeto
Formatter.exe C:\Projetos\MeuApp\src

# Abrir a interface de configuração
Formatter.exe /config

# Configurar e depois formatar
Formatter.exe C:\Projetos\MeuApp\src /config
```

> O `Formatter.config` é buscado primeiro no mesmo diretório do executável, depois no diretório de trabalho atual.

---

## Uso — Plugin da IDE

Com o plugin instalado, pressione **`Ctrl+Alt+F`** em qualquer arquivo `.pas`, `.dpr`, `.dpk` ou `.inc` aberto no editor para formatá-lo instantaneamente.

As configurações do plugin podem ser ajustadas em **Tools → Options → Delphi Formatter**.

---

## Configuração

Todas as regras de formatação ficam no arquivo `Formatter.config` (JSON). As principais categorias são:

| Categoria | O que controla |
|---|---|
| **Editor** | Tamanho do tab, tamanho da indentação, uso de tabs vs. espaços |
| **Indentation** | Indentação de blocos `begin/end`, `case`, `asm`, diretivas de compilador, continuação de linha |
| **Spaces** | Espaços ao redor de operadores (`+`, `-`, `*`, `/`, `:=`), vírgulas, ponto e vírgula, colchetes |
| **Linebreaks** | Quebra de linha após `begin`, antes de `else`, entre declarações de variáveis, após `uses` |
| **Align** | Alinhamento de declarações de variáveis e constantes |

Para editar visualmente, use a interface gráfica:

```bash
Formatter.exe /config
```

---

## Estrutura do Projeto

```
Formatter/
├── Formatter.exe               Executável CLI (gerado)
├── Formatter.config            Regras de formatação (JSON)
├── FormatterIDEPlugin.dpk      Projeto do plugin para a IDE
├── src/
│   ├── Formatter.dpr           Projeto do executável CLI
│   ├── uFormatter.Main.pas     Ponto de entrada do CLI
│   ├── Model/
│   │   └── uFormatter.Config.pas         Leitura e escrita do Formatter.config
│   ├── View/
│   │   ├── uFormatter.Config.View.pas    Tela de configuração (FMX, usada pelo CLI)
│   │   └── uFormatter.Config.OptionsFrame.pas  Frame de opções (usada pelo plugin da IDE)
│   └── Controller/
│       ├── uDelphi.Lexer.pas             Lexer/tokenizador do código Delphi
│       ├── uDelphi.Formatter.pas         Motor de formatação
│       └── uFormatter.IDEPlugin.pas      Integração OTA com a IDE
```

---

## Arquivos suportados

`.pas` · `.dpr` · `.dpk` · `.inc`

---

## Requisitos

- **Delphi** 12 (Embarcadero RAD Studio 37.0) ou superior
- Para o plugin: IDE do Delphi com suporte a pacotes OTA (`designide`)