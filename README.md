# Delphi Formatter

> ⚠️ **Aviso:** Esta aplicação encontra-se atualmente em versão **BETA**. Algumas funcionalidades podem estar instáveis ou sujeitas a alterações.

Este projeto é uma ferramenta de formatação de código que utiliza o motor e o arquivo de configuração (`Formatter.config`) do antigo formatador nativo do Delphi (Embarcadero). O objetivo é fornecer uma maneira simples e eficiente de manter o código-fonte padronizado, respeitando as regras de estilo definidas pela sua equipe.

## ⚙️ Configuração

As regras de formatação — como tamanho da indentação, uso de espaços, alinhamento de variáveis e quebras de linha — ficam armazenadas no arquivo `Formatter.config`. 

Para facilitar a edição desses parâmetros, a aplicação possui uma interface gráfica moderna e intuitiva (com suporte a múltiplos idiomas, incluindo Português e Inglês).

Para abrir a tela de configuração, execute o formatador via linha de comando passando o parâmetro `/config`:

```bash
formatter.exe /config
```

Ao executar este comando, a interface de configuração será aberta, permitindo ajustar visualmente todas as opções disponíveis para **Delphi** e **C++**. Ao salvar, o arquivo `Formatter.config` será atualizado automaticamente.

## ✨ Funcionalidades

*   **Motor Nativo:** Baseado nas opções de formatação robustas e consagradas do Delphi (suportando regras de `Indentation`, `Spaces`, `LineBreaks` e `Align`).
*   **Suporte Multi-Linguagem (Código):** Permite configurar regras separadas para código **Delphi** e **C++**.
*   **Interface Gráfica Embutida:** Acesso rápido às configurações através da flag `/config`, sem a necessidade de editar o XML manualmente.
*   **Internacionalização (UI):** Interface de configuração com suporte a idiomas (Inglês e Português do Brasil), facilitando o entendimento de cada regra.

## 🚀 Exemplos de Uso

Abaixo estão os principais comandos suportados pela ferramenta (via terminal/prompt de comando):

**1. Abrir a Interface de Configuração:**
Abre a janela para editar as regras do arquivo `Formatter.config`.
```bash
formatter.exe /config
```

**2. Formatar um arquivo específico (Exemplo):**
Executa o formatador em um arquivo de código-fonte, aplicando as regras definidas no `Formatter.config`.
```bash
formatter.exe "C:\Caminho\Para\Seu\Arquivo.pas"
```

*(Nota: Certifique-se de que o arquivo `Formatter.config` esteja no mesmo diretório do executável `formatter.exe` para que as regras sejam aplicadas corretamente durante a formatação).*

## 📂 Estrutura de Arquivos

*   `formatter.exe`: O executável principal da aplicação (responsável pela formatação e pela interface de configuração).
*   `Formatter.config`: Arquivo XML contendo as regras de formatação (gerado/atualizado via interface).
