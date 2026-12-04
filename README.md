<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/icon-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="docs/images/icon-light.png">
    <img alt="Ícone do QuaQuad" src="docs/images/icon-light.png" width="128">
  </picture>
</p>

<h1 align="center">QuaQuad</h1>

<p align="center">
  <strong>Aplicativo nativo para macOS (SwiftUI + IOKit + IOUSBHost + CoreAudio) para configurar qualquer microfone da linha HyperX QuadCast — 1ª Geração (<code>QuadCast</code> e <code>QuadCast S</code>) e 2ª Geração (<code>QuadCast 2</code> e <code>QuadCast 2 S</code>) — sem precisar do HyperX NGENUITY do Windows.</strong>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-14.0%2B-black?logo=apple" alt="macOS 14+">
  <img src="https://img.shields.io/badge/Swift-5.0-F05138?logo=swift&logoColor=white" alt="Swift 5">
  <img src="https://img.shields.io/badge/License-MIT-green.svg" alt="License: MIT">
</p>

> [!NOTE]
> **Aviso de Testes:** Este aplicativo ainda **não foi totalmente testado em todos os modelos** por falta de equipamento (os testes físicos foram feitos em um **HyperX QuadCast 2**). Qualquer sugestão, relato de bug, teste em outros modelos ou correção (via *Issues* ou *Pull Requests*) é muito bem-vinda!

---

## Modelos Suportados (1ª e 2ª Geração)

O **QuaQuad** identifica automaticamente o modelo e a geração do microfone conectado via USB (tanto revisões originais **Kingston `0x0951`** quanto **HP `0x03F0`**) e adapta os controles disponíveis ao hardware real:

| Modelo | Geração | VID : PIDs Suportados | Áudio (Ganho / Mute / VU) | Padrão Polar & HPF | Iluminação LED |
| :--- | :---: | :--- | :--- | :--- | :--- |
| **HyperX QuadCast** | 1ª Geração | `0x0951:0x16DF` (Kingston)<br>`0x03F0:0x058B`, `0x0D8B`, `0x0B8C` (HP) | CoreAudio UAC (Ganho, Mute + VU Meter) | Seletor físico traseiro (guia visual no app) | LED vermelho fixo por hardware (sem controle USB) |
| **HyperX QuadCast S** | 1ª Geração | `0x0951:0x171F` (Kingston)<br>`0x03F0:0x0F8B`, `0x028C`, `0x048C`, `0x068C` (HP) | CoreAudio UAC (Ganho, Mute + VU Meter) | Seletor físico traseiro (guia visual no app) | **RGB Dual-Zone** via USB `0x04/0xF2` (cores, brilho, Sólido, Respiração, Onda, Ciclo RGB) |
| **HyperX QuadCast 2** | 2ª Geração | Áudio: `0x03F0:0x07B4`<br>LED: `0x03F0:0x09AF` | RealtekV7 HID `0x77` (Ganho, Mute + VU Meter) | **Controle completo via USB** (Padrão Polar + HPF) | **LED Vermelho Monocromático** via USB `0x04/0xF2` (brilho 0–100%, liga/desliga, Respiração) |
| **HyperX QuadCast 2 S** | 2ª Geração | Áudio: `0x03F0:0x0D84`, `0x0FB4`<br>LED: `0x03F0:0x02B5` | RealtekV7 HID `0x77` (Ganho, Mute, Fone, Monitoramento + VU) | **Controle completo via USB** (Padrão Polar + HPF) | **RGB Completo** via `UniversalProtocol` (cores, brilho e efeitos RGB) |

---

## Download e Instalação

1. Baixe o instalador correspondente ao processador do seu Mac:
   - **Apple Silicon (M1, M2, M3, M4 — `arm64`):** **[`releases/QuaQuad.dmg`](releases/QuaQuad.dmg)**
   - **Mac com chip Intel (`x86_64`):** **[`releases/QuaQuad-Intel.dmg`](releases/QuaQuad-Intel.dmg)**
2. Abra o arquivo `.dmg` e arraste **QuaQuad.app** para a pasta **Applications**.
3. Como o app é gratuito, open-source e usa assinatura local (*ad-hoc*, sem certificado pago da Apple Developer Program), na primeira vez o macOS exibirá o aviso ***"O Item QuaQuad Não Foi Aberto — A Apple não pôde verificar se o item QuaQuad está livre de algum malware..."***.

### Como liberar o QuaQuad na primeira abertura (escolha 1 das opções)

**Opção 1 — Pelos Ajustes do Sistema (sem Terminal):**
1. No aviso, clique em **OK** *(não clique em "Mover para o Lixo")*.
2. Abra **Ajustes do Sistema** → **Privacidade e Segurança**.
3. Role até a seção **Segurança**, onde aparecerá *"QuaQuad foi bloqueado..."*, e clique em **Abrir Mesmo Assim**.
4. Confirme com sua senha ou Touch ID e abra o **QuaQuad** normalmente (só é necessário fazer isso uma vez).

**Opção 2 — Pelo Terminal (1 comando):**
```bash
xattr -cr /Applications/QuaQuad.app
```

> **Requisitos:** macOS 14.0 (Sonoma) ou superior • Apple Silicon ou Intel • Qualquer **HyperX QuadCast** (1, S, 2 ou 2 S) conectado via USB.

---

## Capturas de Tela

### Aba Áudio & Hub Visual de Padrão Polar
Controle de **Mute** sincronizado com o sensor físico, **Ganho (0–100%)**, **Filtro Passa-Alta (HPF)**, **Medidor VU (CoreAudio)** e um **Hub Visual de Padrão Polar** interativo com curvas reais de captação.

<p align="center">
  <img src="docs/images/audio-tab.png" alt="Aba Áudio e Hub Visual de Padrão Polar" width="600">
</p>

### Aba Iluminação & Hub Visual do Microfone
Detecta automaticamente se o microfone conectado possui **LED Vermelho Fixo** (*QuadCast 1*), **LED Monocromático Vermelho** (*QuadCast 2*) ou **RGB Completo** (*QuadCast S / QuadCast 2 S*), exibindo uma pré-visualização ao vivo da grade iluminada, controle de **Intensidade (0–100%)**, **Ligar/Desligar LED** e modos (**Sólido**, **Respiração**, **Desligado**, além de **Onda**, **Ciclo RGB** e seletor de cores em modelos RGB).

<p align="center">
  <img src="docs/images/lighting-tab.png" alt="Aba Iluminação e Hub Visual do Microfone" width="600">
</p>

### Aba Configurações (Tema, Idioma & Dispositivo) & Barra de Menus
Escolha o **Tema** do app (**Padrão do Sistema**, **Claro** ou **Escuro**), altere o **Idioma** instantaneamente (**Português**, **English** ou **Español**) — também acessíveis por `⌘,` —, visualize os metadados USB/HID, status do controlador de LED, taxa de amostragem CoreAudio e log em tempo real dos pacotes HID, além de controles rápidos na **Menu Bar** do macOS. *(Dica: clique no mini patinho em cima do **d** de `QuaQuad` 🦆)*

<p align="center">
  <img src="docs/images/device-tab.png" alt="Aba Configurações, Tema e Log HID" width="540">
  &nbsp;&nbsp;
  <img src="docs/images/menubar.png" alt="Menu da Barra Superior" width="230">
</p>

### Ícone Adaptativo ao Tema do macOS
O ícone do **QuaQuad** altera automaticamente o fundo entre **Claro** e **Escuro** conforme o tema escolhido no macOS (tanto no Asset Catalog quanto dinamicamente no Dock):

<p align="center">
  <img src="docs/images/icon-light.png" alt="Ícone Modo Claro" width="112">
  &nbsp;&nbsp;&nbsp;&nbsp;
  <img src="docs/images/icon-dark.png" alt="Ícone Modo Escuro" width="112">
</p>

---

## Funcionalidades

- **Detecção Automática Multi-Geração (Hot-Plug):** reconhece automaticamente qualquer modelo **QuadCast 1**, **QuadCast S**, **QuadCast 2** ou **QuadCast 2 S** (Kingston `0x0951` e HP `0x03F0`) via `IOHIDManager` e `IOUSBHost`.
- **Sincronização Bidirecional com o Hardware:** na 2ª geração, alterações feitas diretamente no microfone (toque no sensor de *mute*, giro do *knob* de ganho ou troca física de padrão polar) atualizam a interface em tempo real; na 1ª geração, Ganho e Mute são sincronizados diretamente via **CoreAudio UAC**.
- **Hub Visual de Padrão Polar:** seleção visual dos 4 padrões (**Cardioide**, **Omnidirecional**, **Estéreo** e **Bidirecional**) com curvas polares desenhadas em `Canvas` (controle via USB na 2ª geração e guia visual interativo na 1ª geração).
- **Hub Visual de Iluminação com Detecção de Capacidade:**
  - **HyperX QuadCast (1ª Geração):** identifica LED vermelho fixo por hardware (vinculado ao sensor de mute).
  - **HyperX QuadCast S (1ª Geração):** habilita controle **RGB Dual-Zone** completo (cores, brilho `0–100%`, Sólido, Respiração, Onda e Ciclo RGB) via protocolo `0x04 0xF2`.
  - **HyperX QuadCast 2 (`0x03F0:0x07B4` / `0x09AF`):** trava automaticamente a cor em **Vermelho HyperX** (hardware monocromático) e controla brilho (`0–100%`), liga/desliga e efeito **Respiração** diretamente no LED físico.
  - **HyperX QuadCast 2 S (`0x03F0:0x0D84` ou `0x0FB4` / `0x02B5`):** habilita seletor de cor RGB completo, presets de cores e efeitos RGB via `UniversalProtocol`.
- **Tema Personalizável, Multi-Idioma & Ícone Adaptativo:** alterne entre **Padrão do Sistema**, **Claro** e **Escuro** e mude o idioma instantaneamente (**Português**, **English** ou **Español**) na aba **Configurações** (ou `⌘,`). O ícone do app adapta seu fundo automaticamente ao tema claro/escuro do macOS.
- **Processamento DSP:** ativa/desativa o **Filtro Passa-Alta (High-Pass Filter)** embarcado no DSP Realtek (2ª geração).
- **Medidor de Entrada (VU Meter):** monitoramento opcional via `AVAudioEngine` / `CoreAudio`.
- **Menu Bar Extra:** controles rápidos de Mute, Ganho, Padrão Polar, HPF e Brilho do LED direto da barra de menus do macOS.

---

## Como o Projeto Foi Feito (Vibe Coding com IA, Engenharia Reversa & Arquitetura)

O HyperX NGENUITY oficial é distribuído apenas para Windows. Este projeto foi **100% feito com *vibe coding* usando IA**, desenvolvido em duas etapas: **engenharia reversa do software oficial** e **implementação nativa em Swift/SwiftUI** para macOS sem depender de máquinas virtuais.

### 1. Engenharia Reversa do HyperX NGENUITY com REA & IA
Utilizando **IA** em conjunto com a ferramenta **REA (Reverse Engineer Anything)** sobre o instalador `HyperX_NGENUITY_Installer.exe`:
- Extraímos o serviço de comunicação de hardware (`hxn-srv-communication-hub`) e os metadados do aplicativo.
- Analisamos os protocolos de comunicação USB/HID usados pelo serviço (`RealtekV7Protocol` e `UniversalProtocol`), além de validar cada pacote diretamente contra um **HyperX QuadCast 2** real conectado via USB no macOS.

### 2. Arquitetura USB da Linha HyperX QuadCast
Os microfones da linha QuadCast utilizam combinações específicas de interfaces USB/HID e CoreAudio:

| Dispositivo | VID : PID | Função | Transporte no macOS |
| :--- | :--- | :--- | :--- |
| **Audio + DSP (QuadCast 2)** | `0x03F0:0x07B4` | Áudio USB, Mute, Ganho, Padrão Polar, HPF | `IOHIDManager` — Interface #2 (`UsagePage 0xFFC0`, `Report ID 0x77`, 64 bytes) |
| **Controlador LED (QuadCast 2)** | `0x03F0:0x09AF` | Controle do LED vermelho da grade | `IOUSBHostInterface` — Interface #0 (`UsagePage 0xFF90`, Control `SET_REPORT` Feature `wValue=0x0300`, 64 bytes) |
| **Audio + DSP (QuadCast 2 S)** | `0x03F0:0x0D84` / `0x0FB4` | Áudio USB + Monitoramento | `IOHIDManager` (`RealtekV7`, 64 bytes) |
| **Controlador RGB (QuadCast 2 S)** | `0x03F0:0x02B5` | Iluminação RGB endereçável | `IOHIDManager` (`UniversalProtocol`, 64 bytes) |
| **QuadCast S (1ª Geração)** | `0x0951:0x171F` / `0x03F0:0x0F8B, 028C, 048C, 068C` | Áudio CoreAudio + RGB Dual-Zone | `CoreAudio` (Ganho/Mute) + `IOUSBHostInterface` (`0x04/0xF2`, 64 bytes) |
| **QuadCast 1 (1ª Geração)** | `0x0951:0x16DF` / `0x03F0:0x058B, 0D8B, 0B8C` | Áudio CoreAudio (LED fixo hardware) | `CoreAudio` (Ganho/Mute/VU Meter) |

### 3. Protocolos Implementados

#### Áudio & DSP — `RealtekV7Protocol` (`Report ID 0x77`, 64 bytes)
Todos os comandos de áudio da 2ª geração utilizam relatórios HID de 64 bytes no formato `[0x77, opcode, valor, 0x00...]`:

| Recurso | GET | SET | Valores |
| :--- | :--- | :--- | :--- |
| **Device Info** | `77 81` | — | VID, PID, `bcdDevice`, fabricante |
| **Padrão Polar (QuadCast 2)** | `77 85` | `77 05 <val>` | `0x00` Cardioide • `0x01` Omnidirecional • `0x02` Estéreo • `0x03` Bidirecional |
| **Padrão Polar (QuadCast 2 S)** | `77 85` | `77 05 <val>` | `0x00` Bidirecional • `0x01` Cardioide • `0x02` Omnidirecional • `0x03` Estéreo |
| **Mic Mute** | `77 86` | `77 06 <val>` | `0x00` Ativo • `0x01` Mutado |
| **High-Pass Filter** | `77 87` | `77 07 <val>` | `0x00` Desligado • `0x01` Ligado |
| **Ganho do Mic** | `77 88` | `77 08 <val>` | `0x00`..`0x64` (`0`..`100%`) |

#### Iluminação LED — Protocolo Direto `0x04 0xF2` + `0x81` (`QuadCast 2` e `QuadCast S`)
Via `IOUSBHostInterface` (Interface #0) usando transferências de controle HID `SET_REPORT` Feature (`bmRequestType = 0x21`, `bRequest = 0x09`, `wValue = 0x0300`, `wIndex = 0x0000`, `wLength = 64`):

1. **Pacote de Cabeçalho (64B):** `[0x04, 0xF2, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00...]`
2. **Pacote de Frame (64B):** `[0x81, R_sup, G_sup, B_sup, 0x81, R_inf, G_inf, B_inf, 0x00...]`

Os pacotes são atualizados em um loop assíncrono leve (~55 ms) enquanto o controle de iluminação está ativo, mantendo o brilho/cor escolhidos e permitindo efeitos animados (**Respiração**, **Onda**, **Ciclo RGB**) diretamente no hardware.

---

## Estrutura do Projeto

```text
QuaQuad/
├── QuaQuad.xcodeproj/              # Projeto Xcode (gera QuaQuad.app, macOS 14.0+, Swift 5)
├── QuaQuad/
│   ├── QuaQuadApp.swift            # Entry point (Window QuaQuad + Settings + MenuBarExtra)
│   ├── Assets.xcassets/            # Ícone adaptativo Light/Dark (AppIcon, AppIconLight, AppIconDark)
│   ├── Models/
│   │   └── QuadCastModels.swift    # Modelos 1ª/2ª gen, padrões polares, RGBColor e AppTheme
│   ├── Protocol/
│   │   ├── RealtekV7Protocol.swift # Montagem/parse dos pacotes 0x77 (áudio/DSP)
│   │   └── UniversalProtocol.swift # Pacotes 0x04/0xF2 (QuadCast 2 / S) e UniversalProtocol (2 S)
│   ├── USB/
│   │   ├── QuadCastHIDManager.swift         # IOHIDManager (2ª gen) + USB/CoreAudio (1ª gen)
│   │   └── QuadCastLightingController.swift # IOUSBHost (0x04/0xF2) + IOHIDManager (0x02B5)
│   ├── Audio/
│   │   └── CoreAudioMonitor.swift  # Metadados CoreAudio, Ganho/Mute UAC e VU Meter
│   └── Views/
│       ├── ContentView.swift       # Janela principal, status USB e abas
│       ├── AudioControlView.swift  # Controles de áudio, ganho, mute, HPF e VU Meter
│       ├── PolarPatternVisualHub.swift # Hub visual de padrões polares em Canvas
│       ├── LightingControlView.swift   # Hub visual de iluminação e prévia do microfone
│       ├── DeviceInfoView.swift    # Tema, informações técnicas e log de pacotes HID
│       └── MenuBarView.swift       # Popover da barra de menus
├── docs/images/                    # Capturas de tela reais e ícones Claro/Escuro
├── releases/
│   ├── QuaQuad.dmg                 # Instalador para Mac Apple Silicon (arm64)
│   └── QuaQuad-Intel.dmg           # Instalador para Mac com chip Intel (x86_64)
└── LICENSE                         # Licença MIT
```

---

## Como Compilar pelo Código-Fonte

1. Abra [`QuaQuad.xcodeproj`](QuaQuad.xcodeproj) no **Xcode 15+** (macOS 14.0+).
2. Selecione o esquema **QuaQuad** e pressione **⌘R** para compilar e executar o **QuaQuad**.

Ou via linha de comando:

```bash
xcodebuild -project QuaQuad.xcodeproj -scheme QuaQuad -configuration Release build
```

---

## Sobre o Nome

O projeto nasceu inicialmente com o nome técnico *QuadRegulation*, mas eu queria algo mais leve, simpático e fácil de lembrar. O nome **QuaQuad** foi escolhido com a ajuda da minha namorada, fazendo um trocadilho divertido com **QuadCast** (e com o som de um patinho, "quá-quá"), combinando perfeitamente com um app feito para dar voz ao microfone no macOS. ❤️

---

## Licença

Distribuído sob a licença **MIT**. Consulte o arquivo [`LICENSE`](LICENSE) para mais detalhes.

*Este projeto é independente e não possui afiliação oficial com a HP Inc. ou HyperX.*
