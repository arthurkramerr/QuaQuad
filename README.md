# QuadRegulation

**Aplicativo nativo para macOS (SwiftUI + IOKit + IOUSBHost + CoreAudio) para configurar qualquer microfone da linha HyperX QuadCast — 1ª Geração (`QuadCast` e `QuadCast S`) e 2ª Geração (`QuadCast 2` e `QuadCast 2 S`) — sem precisar do HyperX NGENUITY do Windows.**

![macOS 14+](https://img.shields.io/badge/macOS-14.0%2B-black?logo=apple)
![Swift 5](https://img.shields.io/badge/Swift-5.0-F05138?logo=swift&logoColor=white)
![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)

---

## Modelos Suportados (1ª e 2ª Geração)

O **QuadRegulation** identifica automaticamente o modelo e a geração do microfone conectado via USB (tanto revisões originais **Kingston `0x0951`** quanto **HP `0x03F0`**) e adapta os controles disponíveis ao hardware real:

| Modelo | Geração | VID : PIDs Suportados | Áudio (Ganho / Mute / VU) | Padrão Polar & HPF | Iluminação LED |
| :--- | :---: | :--- | :--- | :--- | :--- |
| **HyperX QuadCast** | 1ª Geração | `0x0951:0x16DF` (Kingston)<br>`0x03F0:0x058B`, `0x0D8B`, `0x0B8C` (HP) | CoreAudio UAC (Ganho, Mute + VU Meter) | Seletor físico traseiro (guia visual no app) | LED vermelho fixo por hardware (sem controle USB) |
| **HyperX QuadCast S** | 1ª Geração | `0x0951:0x171F` (Kingston)<br>`0x03F0:0x0F8B`, `0x028C`, `0x048C`, `0x068C` (HP) | CoreAudio UAC (Ganho, Mute + VU Meter) | Seletor físico traseiro (guia visual no app) | **RGB Dual-Zone** via USB `0x04/0xF2` (cores, brilho, Sólido, Respiração, Onda, Ciclo RGB) |
| **HyperX QuadCast 2** | 2ª Geração | Áudio: `0x03F0:0x07B4`<br>LED: `0x03F0:0x09AF` | RealtekV7 HID `0x77` (Ganho, Mute + VU Meter) | **Controle completo via USB** (Padrão Polar + HPF) | **LED Vermelho Monocromático** via USB `0x04/0xF2` (brilho 0–100%, liga/desliga, Respiração) |
| **HyperX QuadCast 2 S** | 2ª Geração | Áudio: `0x03F0:0x0D84`, `0x0FB4`<br>LED: `0x03F0:0x02B5` | RealtekV7 HID `0x77` (Ganho, Mute, Fone, Monitoramento + VU) | **Controle completo via USB** (Padrão Polar + HPF) | **RGB Completo** via `UniversalProtocol` (cores, brilho e efeitos RGB) |

---

## Download e Instalação

1. Baixe o instalador em **[`releases/QuadRegulation.dmg`](releases/QuadRegulation.dmg)**.
2. Abra o arquivo `.dmg` e arraste **QuadRegulation.app** para a pasta **Applications**.
3. Como o app usa assinatura local (*ad-hoc*, sem conta Apple Developer paga), na primeira abertura clique com o **botão direito → Abrir** (ou rode no Terminal):

```bash
xattr -cr /Applications/QuadRegulation.app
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
Detecta automaticamente se o microfone conectado possui **LED Monocromático Vermelho** (*HyperX QuadCast 2*) ou **RGB Completo** (*HyperX QuadCast 2 S*), exibindo uma pré-visualização ao vivo da grade iluminada, controle de **Intensidade (0–100%)**, **Ligar/Desligar LED** e modos (**Sólido**, **Respiração**, **Desligado** — além de **Onda**, **Ciclo RGB** e seletor de cores em modelos RGB).

<p align="center">
  <img src="docs/images/lighting-tab.png" alt="Aba Iluminação e Hub Visual do Microfone" width="600">
</p>

### Aba Dispositivo & Barra de Menus
Exibe metadados USB/HID, status do controlador de LED, taxa de amostragem CoreAudio e log em tempo real dos pacotes HID trocados com o hardware, além de acesso rápido na **Menu Bar** do macOS.

<p align="center">
  <img src="docs/images/device-tab.png" alt="Aba Dispositivo e Log HID" width="540">
  &nbsp;&nbsp;
  <img src="docs/images/menubar.png" alt="Menu da Barra Superior" width="230">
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
- **Processamento DSP:** ativa/desativa o **Filtro Passa-Alta (High-Pass Filter)** embarcado no DSP Realtek.
- **Medidor de Entrada (VU Meter):** monitoramento opcional via `AVAudioEngine` / `CoreAudio`.
- **Menu Bar Extra:** controles rápidos de Mute, Ganho, Padrão Polar, HPF e Brilho do LED direto da barra de menus do macOS.

---

## Como o Projeto Foi Feito (Engenharia Reversa & Arquitetura)

O HyperX NGENUITY oficial é distribuído apenas para Windows. Para criar um aplicativo 100% nativo no macOS sem depender de máquinas virtuais, o projeto foi desenvolvido em duas etapas: **engenharia reversa do software oficial** e **implementação nativa em Swift/SwiftUI**.

### 1. Engenharia Reversa do HyperX NGENUITY
Utilizando a ferramenta **REA (Reverse Engineer Anything)** sobre o instalador `HyperX_NGENUITY_Installer.exe`:
- Extraímos o serviço de comunicação de hardware (`hxn-srv-communication-hub`) e os metadados do aplicativo.
- Analisamos os protocolos de comunicação USB/HID usados pelo serviço (`RealtekV7Protocol` e `UniversalProtocol`), além de validar cada pacote diretamente contra um **HyperX QuadCast 2** real conectado via USB no macOS.

### 2. Arquitetura USB do HyperX QuadCast 2
Ao conectar o HyperX QuadCast 2 ao Mac, o hardware expõe **dois dispositivos USB distintos** sob o Vendor ID da HP/HyperX (`0x03F0`):

| Dispositivo | VID : PID | Função | Transporte no macOS |
| :--- | :--- | :--- | :--- |
| **Audio + DSP Realtek** | `0x03F0:0x07B4` | Áudio USB, Mute, Ganho, Padrão Polar, HPF | `IOHIDManager` — Interface #2 (`UsagePage 0xFFC0`, `Report ID 0x77`, 64 bytes) |
| **Controlador LED (QuadCast 2)** | `0x03F0:0x09AF` | Controle do LED vermelho da grade | `IOUSBHostInterface` — Interface #0 (`UsagePage 0xFF90`, Control `SET_REPORT` Feature `wValue=0x0300`, 64 bytes) |
| **Audio + DSP (QuadCast 2 S)** | `0x03F0:0x0D84` / `0x0FB4` | Áudio USB + Monitoramento | `IOHIDManager` (`RealtekV7`, 64 bytes) |
| **Controlador RGB (QuadCast 2 S)** | `0x03F0:0x02B5` | Iluminação RGB endereçável | `IOHIDManager` (`UniversalProtocol`, 64 bytes) |

### 3. Protocolos Implementados

#### Áudio & DSP — `RealtekV7Protocol` (`Report ID 0x77`, 64 bytes)
Todos os comandos de áudio utilizam relatórios HID de 64 bytes no formato `[0x77, opcode, valor, 0x00...]`:

| Recurso | GET | SET | Valores |
| :--- | :--- | :--- | :--- |
| **Device Info** | `77 81` | — | VID, PID, `bcdDevice`, fabricante |
| **Padrão Polar** | `77 85` | `77 05 <val>` | `0x00` Cardioide • `0x01` Omnidirecional • `0x02` Estéreo • `0x03` Bidirecional |
| **Mic Mute** | `77 86` | `77 06 <val>` | `0x00` Ativo • `0x01` Mutado |
| **High-Pass Filter** | `77 87` | `77 07 <val>` | `0x00` Desligado • `0x01` Ligado |
| **Ganho do Mic** | `77 88` | `77 08 <val>` | `0x00`..`0x64` (`0`..`100%`) |

> O mapeamento de padrões polares acima foi validado fisicamente no **QuadCast 2 (`0x07B4`)**, pois difere da ordem usada na variante **QuadCast 2 S**.

#### Iluminação LED — Controlador `0x09AF` (Protocolo Direto `0x04 0xF2` + `0x81`)
No QuadCast 2 monocromático (`0x09AF`), a Interface #0 não possui *endpoint* IN de interrupção, permitindo acesso direto e sem conflito via `IOUSBHostInterface` usando transferências de controle HID `SET_REPORT` Feature (`bmRequestType = 0x21`, `bRequest = 0x09`, `wValue = 0x0300`, `wIndex = 0x0000`, `wLength = 64`):

1. **Pacote de Cabeçalho (64B):** `[0x04, 0xF2, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x01, 0x00...]`
2. **Pacote de Frame (64B):** `[0x81, R, 0x00, 0x00, 0x81, R, 0x00, 0x00, 0x00...]` (onde `R` varia de `0x00` a `0xFF`)

Os pacotes são atualizados em um loop assíncrono leve (~55 ms) enquanto o controle de iluminação está ativo, mantendo o brilho escolhido fixo e permitindo o efeito **Respiração** diretamente no hardware.

---

## Estrutura do Projeto

```text
QuadRegulation/
├── QuadRegulation.xcodeproj/       # Projeto Xcode (macOS 14.0+, Swift 5)
├── QuadRegulation/
│   ├── QuadRegulationApp.swift     # Entry point (Window + MenuBarExtra)
│   ├── Models/
│   │   └── QuadCastModels.swift    # Padrões polares, modos LED, RGBColor e capacidades
│   ├── Protocol/
│   │   ├── RealtekV7Protocol.swift # Montagem/parse dos pacotes 0x77 (áudio/DSP)
│   │   └── UniversalProtocol.swift # Pacotes 0x04/0xF2 (0x09AF) e UniversalProtocol (0x02B5)
│   ├── USB/
│   │   ├── QuadCastHIDManager.swift         # IOHIDManager hot-plug e I/O do DSP Realtek
│   │   └── QuadCastLightingController.swift # IOUSBHost (0x09AF) + IOHIDManager (0x02B5)
│   ├── Audio/
│   │   └── CoreAudioMonitor.swift  # Metadados CoreAudio e VU Meter via AVAudioEngine
│   └── Views/
│       ├── ContentView.swift       # Janela principal, status USB e abas
│       ├── AudioControlView.swift  # Controles de áudio, ganho, mute, HPF e VU Meter
│       ├── PolarPatternVisualHub.swift # Hub visual de padrões polares em Canvas
│       ├── LightingControlView.swift   # Hub visual de iluminação e prévia do microfone
│       ├── DeviceInfoView.swift    # Informações técnicas e log de pacotes HID
│       └── MenuBarView.swift       # Popover da barra de menus
├── docs/images/                    # Capturas de tela reais do aplicativo
├── releases/
│   └── QuadRegulation.dmg          # Instalador pronto para macOS
└── LICENSE                         # Licença MIT
```

---

## Como Compilar pelo Código-Fonte

1. Abra [`QuadRegulation.xcodeproj`](QuadRegulation.xcodeproj) no **Xcode 15+** (macOS 14.0+).
2. Selecione o esquema **QuadRegulation** e pressione **⌘R** para compilar e executar.

Ou via linha de comando:

```bash
xcodebuild -project QuadRegulation.xcodeproj -scheme QuadRegulation -configuration Release build
```

---

## Licença

Distribuído sob a licença **MIT**. Consulte o arquivo [`LICENSE`](LICENSE) para mais detalhes.

*Este projeto é independente e não possui afiliação oficial com a HP Inc. ou HyperX.*
