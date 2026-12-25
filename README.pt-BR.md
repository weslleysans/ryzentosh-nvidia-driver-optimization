# Ryzentosh + driver NVIDIA NullMoth no macOS Tahoe 26: Guia de Otimização e Correções

[English](README.md) | **Português (Brasil)**

Correções e otimizações reais, com medições, para um Hackintosh com **CPU AMD Ryzen** e **GPU NVIDIA RTX**
no **macOS Tahoe 26**, usando o **driver NVIDIA da comunidade NullMoth**.

> **Sem afiliação com o NullMoth.** Este guia usa o driver de código aberto do NullMoth
> ([nullmoth/nvidia-macos-driver](https://github.com/nullmoth/nvidia-macos-driver)). Todo o crédito do driver é dos autores dele.
> Este repositório só documenta ajustes de configuração, contornos e medições feitos em uma máquina.
> Ele não redistribui o driver.

## Testado em
| Peça | Valor |
|---|---|
| macOS | Tahoe 26.7.4 |
| Driver | NullMoth NVIDIA driver 3.4.1 (plugin Metal NVMTL sobre NVK/Mesa Vulkan) |
| CPU | AMD Ryzen 5 3600 |
| Placa-mãe | ASUS TUF B550M-PLUS |
| GPU | ASUS ROG Strix GeForce RTX 3070 OC (NVIDIA RTX 3070) |
| SSD (macOS) | Pichau PG512X, 512 GB SATA |
| RAM | 4x8 GB DDR4 (DOCP 3200 MHz) |
| Boot | OpenCore |
| Wi-Fi / Bluetooth | Intel AX200 (Wi-Fi 6 + Bluetooth), driver [ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm) 0.8.0-alpha.1 + BTLEAdvFixup 0.9.14 |
| Celular | iPhone 15 Pro (iPhone16,1), iOS 27.2.1 |
| Monitor | 1080p @ 144 Hz |


## Como usar este guia
Cada item tem: sintoma, causa, correção, **como desfazer** e resultado medido.
Faça UM item por vez, reinicie quando o item pedir, e teste antes de seguir.
Todo comando `sudo` abaixo pode ser colado no Terminal. Antes de mexer, faça backup (já está nos comandos).
Regras de segurança:
- Nunca apague nem formate o disco do Windows.
- Se o Mac não subir depois de um item: no menu do OpenCore (pendrive 1401) escolha
  "Start once without NVIDIA driver", e depois aplique o "Como desfazer" do item.
- Uma atualização do driver pelo app 1401 sobrescreve os itens 4, 6 e 11. Reaplique depois. Recriar ou atualizar a EFI por ele
  apaga os patches de kernel do item 20: aplique de novo.

## Índice
1. [Rede: Wi-Fi, Bluetooth, AirDrop, Instant Hotspot, Handoff, Câmera de Continuidade e AWDL (Intel AX200 com ForbiddenItlwm)](#1-rede-wi-fi-bluetooth-airdrop-instant-hotspot-handoff-câmera-de-continuidade-e-awdl-intel-ax200-com-forbiddenitlwm)
2. [Mission Control, trocar de mesa e janelas com CPU alta (WindowServer)](#2-mission-control-trocar-de-mesa-e-janelas-com-cpu-alta-windowserver)
3. [Chrome travando: ligar a aceleração de hardware](#3-chrome-travando-ligar-a-aceleração-de-hardware)
4. [Abrir apps mais rápido (dylib do Vulkan sem 2.964 "binds" inúteis)](#4-abrir-apps-mais-rápido-dylib-do-vulkan-sem-2964-binds-inúteis)
5. [Cache de importação de superfícies (menos CPU ao trocar de mesa)](#5-cache-de-importação-de-superfícies-menos-cpu-ao-trocar-de-mesa)
6. [Ícones dos apps sumidos na busca do Spotlight (compilar o plugin do driver)](#6-ícones-dos-apps-sumidos-na-busca-do-spotlight-compilar-o-plugin-do-driver)
7. [Tela de bloqueio piscando/travando (SIGFPE no loginwindow, VFX/AvatarKit)](#7-tela-de-bloqueio-piscandotravando-sigfpe-no-loginwindow-vfxavatarkit)
8. [Troca de mesa (Space) congelando o mouse por ~100-300 ms](#8-troca-de-mesa-space-congelando-o-mouse-por-100-300-ms)
9. [Gravação de tela com OBS: use NVENC e desligue a prévia](#9-gravação-de-tela-com-obs-use-nvenc-e-desligue-a-prévia)
10. [Análise de mídia gastando CPU e disco (Quick Look em vídeo, `mediaanalysisd`)](#10-análise-de-mídia-gastando-cpu-e-disco-quick-look-em-vídeo-mediaanalysisd)
11. [Chrome: sites WebGL2 perdendo o contexto (igloo.inc) e GPU caindo em vídeo (duas correções no driver)](#11-chrome-sites-webgl2-perdendo-o-contexto-iglooinc-e-gpu-caindo-em-vídeo-duas-correções-no-driver)
12. [Boot travando em `NVRM-xnu: bar1: placing BAR1` (o maior problema; resolvido bloqueando o NVMe do Windows no macOS)](#12-boot-travando-em-nvrm-xnu-bar1-placing-bar1-o-maior-problema-resolvido-bloqueando-o-nvme-do-windows-no-macos)
13. [DOCP/XMP na BIOS (RAM de 2400 para 3200 MHz)](#13-docpxmp-na-bios-ram-de-2400-para-3200-mhz)
14. [Ligar o TRIM em um SSD SATA genérico](#14-ligar-o-trim-em-um-ssd-sata-genérico)
15. [Testado e DESCARTADO (para nao perder tempo)](#15-testado-e-descartado-para-nao-perder-tempo)
16. [Problemas conhecidos: o que testamos, o que tentamos e o que continua sem solução](#16-problemas-conhecidos-o-que-testamos-o-que-tentamos-e-o-que-continua-sem-solução)
17. [Virtualização num AMD Ryzen (Hypervisor.framework com AMDHV; emulador Android com GPU e todos os núcleos)](#17-virtualização-num-amd-ryzen-hypervisorframework-com-amdhv-emulador-android-com-gpu-e-todos-os-núcleos)
18. [Docker Desktop num Hackintosh com AMD Ryzen](#18-docker-desktop-num-hackintosh-com-amd-ryzen)
19. [Ícones dos apps recarregando toda vez em Aplicativos e no Spotlight (índice de ícones antigo)](#19-ícones-dos-apps-recarregando-toda-vez-em-aplicativos-e-no-spotlight-índice-de-ícones-antigo)
20. [O Mac todo e o Chrome engasgam: o write-combining está desligado (patch de kernel AMD)](#20-o-mac-todo-e-o-chrome-engasgam-o-write-combining-está-desligado-patch-de-kernel-amd)
21. [Mac lento com o simulador de iPhone aberto (papel de parede caindo em laço)](#21-mac-lento-com-o-simulador-de-iphone-aberto-papel-de-parede-caindo-em-laço)

---

## 1. Rede: Wi-Fi, Bluetooth, AirDrop, Instant Hotspot, Handoff, Câmera de Continuidade e AWDL (Intel AX200 com ForbiddenItlwm)
**Hardware:** ASUS TUF B550M-PLUS (WI-FI): Intel AX200 (Wi-Fi 6 + Bluetooth) e Realtek 2.5GbE. O cabo (Realtek, `RTL812xLucy.kext`) funciona de cara. **O Wi-Fi NÃO funciona no método padrão, e o AirDrop precisa de um driver que implemente o AWDL** (o Wi-Fi direto da Apple). Aqui está tudo o que tentamos e a configuração final.

| O que tentamos | Resultado |
|---|---|
| `itlwm.kext` 2.3.0 (o que vem no EFI 1401 do NullMoth) | **Kernel panic na pilha de rede** (`soreceive`). Mantido desligado (`Enabled = false`). |
| `itlwm` 2.3.0 recompilado com a correção do double free (PR #1078 do OpenIntelWireless/itlwm) + app HeliPort | **O Mac parou de iniciar** (travou logo depois da linha `placing BAR1`). Revertido. Depois vimos o mesmo tipo de panic em boots anteriores, então talvez não fosse a única causa, mas não repita. |
| AirportItlwm 2.4.0-alpha ([`laobamac/itlwm`](https://github.com/laobamac/itlwm)) + boot-arg `itlwm_he=1` | Wi-Fi, Bluetooth e Handoff funcionaram. **Sem AWDL**: AirDrop, Câmera de Continuidade e Instant Hotspot não funcionaram. Substituído pelo item abaixo. |
| **ForbiddenItlwm 0.8.0-alpha.1** ([`retropineaple/ForbiddenItlwm`](https://github.com/retropineaple/ForbiddenItlwm)) + BTLEAdvFixup 0.9.14 (vem nos mesmos [releases](https://github.com/retropineaple/ForbiddenItlwm/releases)) | **FUNCIONOU. É o que usamos.** Um fork do AirportItlwm com AWDL. |

**O que funciona com o ForbiddenItlwm** (macOS Tahoe 26.7.4, build 25G429, AX200):
- Wi-Fi 6 (802.11ax, 5 GHz, 160 MHz) pela pilha de Wi-Fi do próprio macOS, com o menu Wi-Fi e sem app extra.
- **AirDrop**, do iPhone para o Mac e do Mac para o iPhone.
- **Instant Hotspot**: o iPhone aparece no menu Wi-Fi e conecta no 4G/5G dele com um clique.
- Bluetooth (áudio, dispositivos), Handoff e Área de Transferência Universal. Handoff e Continuidade precisam do **Bluetooth do iPhone LIGADO**.
- As interfaces `awdl0` e `llw0` (usada pela Câmera de Continuidade) são criadas.
- **Câmera de Continuidade** (iPhone como webcam) no FaceTime, no OBS e no Chrome, por cabo e por Wi-Fi, com três correções extras (veja a parte da Câmera de Continuidade no fim deste item).

**O que NÃO funciona:** **Espelhamento do iPhone** (veja 16.8), Sidecar e Universal Control (o autor do driver lista como ainda não suportados; não testamos).

**Instalação** (faça primeiro numa cópia do EFI num pendrive, e guarde um EFI que funcione):
1. Confira o build do macOS com `sw_vers -buildVersion`: precisa ser um dos builds listados nas releases do projeto (usamos o 25G429). Em outro build o driver funciona só como Wi-Fi comum.
2. Baixe na página de releases do projeto os zips **Tahoe** do `ForbiddenItlwm` e do `BTLEAdvFixup`, mais o `SHA256SUMS.txt`, e confira os hashes (`shasum -a 256`).
3. Copie as duas pastas `.kext` para `EFI/OC/Kexts/`.
4. No `config.plist`, `Kernel > Add`, nesta ordem: `Lilu`, `IntelBluetoothFirmware`, `BlueToolFixup`, `BTLEAdvFixup`, `ForbiddenItlwm`. Nos dois últimos, `MinKernel` 25.0.0 e `MaxKernel` 25.99.99.
5. **Desligue** (`Enabled = false`) `AirportItlwm.kext`, `itlwm.kext` e `IntelBTPatcher.kext`. Nunca carregue dois drivers de Wi-Fi juntos, e o `IntelBTPatcher` e o `BTLEAdvFixup` usam a mesma função (o Lilu dá panic com dois plugins no mesmo gancho).
6. Boot-args: acrescente `-btleadv` (necessário para o AirDrop). Para o Instant Hotspot, acrescente também `-btleadvlocalkeys -btleadvirklist`. Se o seu controlador Bluetooth Intel for `8087:0AAA` e travar com o `-btleadvirklist`, use `-btleadvswirk` junto (o nosso é `8087:0029`, sem problema). Mantenha o `itlwm_he=1` (Wi-Fi 6).
7. Reinicie.

**Confira se carregou:**
```bash
ioreg -l -w0 | grep -E '"ItlwmAWDL(InterfaceBuild|BuildCheck)"|"ITLAWDLCoex(Added|Channel|CountryLearned)"|"BTLEAdv(HookRouted|LocalKeys|IrkPatches)"'
ifconfig awdl0 | head -2
```
Esperado: `forbidden-0.8.0-alpha.1`, `BuildCheck` = `verified`, `CoexAdded` = Yes, `CoexChannel` = 149, `BTLEAdvHookRouted` = 1 (e `LocalKeys`/`IrkPatches` = 1 com as flags do hotspot). A placa aprende o seu país por um roteador próximo; até lá o AirDrop cai para o canal 6 (lento).
**Teste do AirDrop:** no iPhone, deixe o AirDrop em "Todos por 10 minutos" e envie um arquivo em cada sentido.
**Como desfazer:** restaure o backup do `config.plist` (ou ponha `ForbiddenItlwm.kext` e `BTLEAdvFixup.kext` em `Enabled = false`, ligue o `AirportItlwm.kext` e o `IntelBTPatcher.kext`, e tire os boot-args `-btleadv*`).
**Antes de atualizar o macOS:** inicie uma vez sem as flags `-btleadv*` (e com o BTLEAdvFixup desligado), atualize, e depois confira se o novo build é suportado. Os remendos ficam só na memória; nada é gravado no disco.
**Resultado:** link Wi-Fi 802.11ax / 160 MHz no canal 64; AirDrop e Instant Hotspot confirmados; `networksetup -getairportnetwork` mostra "not associated" mesmo conectado (defeito só de leitura).
**Regras:** nunca carregue o `itlwm.kext` junto com AirportItlwm/ForbiddenItlwm. É um software experimental que roda dentro do núcleo do macOS: use primeiro um pendrive.

### Câmera de Continuidade (iPhone como webcam): como fizemos funcionar
**Precisa da configuração do ForbiddenItlwm acima** (para a parte sem fio). Testado com iPhone 15 Pro (iOS 27.2) no macOS 26.7.4. Funciona pelo **cabo USB** e pelo **Wi-Fi** no FaceTime, no OBS e no Chrome. Nada no volume selado do sistema nem no EFI é alterado: é uma correção por usuário.

**Três causas separadas, achadas uma a uma:**
1. **O Mac não anunciava nenhum codec de vídeo, então o iPhone não mandava nada** (imagem preta, `start stream failed ... timeout`). O log do `ContinuityCaptureAgent` diz `No supportedPayloads for this hardware` e `Failed to create camera rules!`. O `AVConference` só aceita HEVC quando `-[VCHardwareSettingsMac canDoHEVC]` é verdadeiro, e isso dá falso para a família de CPU definida pelo patch comum do OpenCore "Force CPUFAMILY_INTEL_PENRYN" (`hw.cpufamily` = `0x78ea4fbc`). Correção: fazer `hw.cpufamily` aparecer como Skylake (`0x37fc219f`) **só dentro do `ContinuityCaptureAgent`** (um interposer `DYLD_INSERT_LIBRARIES` no `sysctlbyname`). Não mude o patch do kernel.
2. **A imagem congelava depois de um instante** (todo quadro falha com `VideoDecoder_VTDecompressionCallback ... status=-12909`, `Decoder returned a NULL frame`). O agente pede ao VideoToolbox um decodificador HEVC só por hardware; o NVDEC HEVC da NVIDIA decodifica os quadros-chave mas devolve `-12909` em todo quadro P do fluxo do iPhone (capturamos o fluxo, remontamos a descrição de formato e decodificamos num programa de teste: o software decodifica 100%, o NVDEC só os quadros-chave). Correção: o mesmo interposer remove `RequireHardwareAcceleratedVideoDecoder` e define `EnableHardwareAcceleratedVideoDecoder = false` em `VTDecompressionSessionCreateWithOptions`. O fluxo é 640x480, então decodificar por software é leve. (Também é um bug que vale relatar ao autor do driver.)
3. **FaceTime, OBS e Photo Booth ficam pretos se já estiverem abertos (ou abrirem menos de ~1 s depois de plugar o cabo).** Esses apps só leem a lista de câmeras ao abrir. Depois de plugar o cabo o Mac publica a câmera do iPhone cerca de 1 s depois (logo após a interface de rede USB aparecer, `wired:1`). O macOS envia o aviso de "dispositivo conectado", mas esses apps o ignoram. Contorno: plugue o cabo, espere uns 3 s e só então abra o app (ou reinicie-o). Existe um `holder` **opcional** (`./install.sh --with-holder`) que mantém uma sessão de câmera aberta enquanto a câmera do iPhone existir, deixando o stream já ativo; **não usamos**, porque ele deixa a câmera do iPhone ligada e conectada o tempo todo (bateria). Ele precisa de permissão de câmera, e o macOS a nega em silêncio a um programa iniciado direto pelo launchd (`Policy disallows prompt`); por isso o LaunchAgent o inicia dentro de uma janela do Terminal oculta.

**Velocidade no Wi-Fi:** pelo Wi-Fi tivemos só 3-4 quadros/s (~260 kbps) com o roteador no canal 5 GHz 64 / 160 MHz, porque a placa fica alternando entre o canal do roteador e o canal do AWDL (149). **Colocar o canal 5 GHz do roteador em 149 (80 MHz no máximo) resolveu**; a troca é 80 em vez de 160 MHz para o resto da rede.

**Instalar a correção da Câmera de Continuidade** (código em [`scripts/continuity-camera/`](scripts/continuity-camera)):
```bash
cd scripts/continuity-camera && ./install.sh
```
Depois ligue o iPhone por cabo (ou use o Wi-Fi depois da primeira conexão), bloqueie, segure na horizontal e abra o FaceTime. Precisa das ferramentas de linha de comando do Xcode para compilar os dois programas pequenos.
**Conferir:** `log stream --predicate 'process == "ContinuityCaptureAgent"'` mostra `Created SW video decoder` e `videoRxAvgFrameRate` perto de 30, e nenhuma linha `NULL frame`.
**Como desfazer:** `./uninstall.sh` (restaura o serviço da Apple e remove os dois LaunchAgents), ou apague `~/Library/LaunchAgents/com.local.continuity*.plist` e reinicie.
**Limites conhecidos:** o Photo Booth não mostra a imagem (veja 16.9); sem Espelhamento do iPhone (item 16.8); o início só por Wi-Fi (sem cabo antes) ainda precisa do cabo uma vez porque o telefone reporta `magic:0`; a correção vale só no agente, então não muda a decodificação de nenhum outro app.

### Microfone de Continuidade (iPhone como microfone)
Funciona **só com o cabo USB** (por Wi-Fi o Mac não publica o iPhone enquanto ele informa `magic:0`, o mesmo limite da câmera). O microfone é o dispositivo de áudio do mesmo `ContinuityCaptureAgent` da câmera, e **a correção da câmera acima não o quebra** (teste A/B com o serviço original da Apple: mesmo resultado).
- Aparece em Ajustes > Som > Entrada como "Microfone do <nome>" (tipo "Câmera de Continuidade") cerca de 2 s depois de ligar o cabo.
- **O macOS mantém a entrada anterior (por exemplo a Realtek da placa-mãe)** quando ele aparece, e a gravação abre numa entrada sem sinal. Um app que começa a gravar nesses ~2 s primeiros fica preso na entrada antiga até você clicar em gravar de novo. Correção opcional: `scripts/continuity-camera/install-mic-autoselect.sh` instala um LaunchAgent pequeno que define o microfone do iPhone como entrada padrão assim que ele aparece (por evento, sem polling, ~0% de CPU, uns 5 MB). Só mexe em entrada fabricada pela Apple cujo nome comece com "Microfone do " ou contenha "iPhone" (testado em macOS em português; em outros idiomas o teste de nome pode precisar de ajuste). Desfazer: `uninstall-mic-autoselect.sh`.
- Dica: depois de ligar o cabo, espere uns 3 s antes de gravar.

## 2. Mission Control, trocar de mesa e janelas com CPU alta (WindowServer)
**Sintoma:** Mission Control e animações travam; WindowServer chega a 53-63% de CPU.
**Causa:** o WindowServer espera cada textura ser enviada de forma síncrona. O driver tem uma chave
desligada por padrão que reduz esse custo.
**Correção** (reiniciar depois):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf /Library/GPUBundles/nvmtl/nvrm610.conf.antes-hostpages
sudo python3 - <<'EOF'
p='/Library/GPUBundles/nvmtl/nvrm610.conf'
s=open(p).read()
if '# --- my settings' not in s:
    s += '\n# --- my settings, kept on update ---\n# --- end my settings ---\n'
if 'NVMTL_HOST_PAGES_SHARE' not in s:
    s = s.replace('# --- end my settings ---','NVMTL_HOST_PAGES_SHARE=1\n# --- end my settings ---')
open(p,'w').write(s)
EOF
```
**Como desfazer** (reiniciar depois):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf.antes-hostpages /Library/GPUBundles/nvmtl/nvrm610.conf
```
**Resultado:** Mission Control 53-63% → 25-28% de CPU do WindowServer. Menu e Mission Control bem mais fluidos.

## 3. Chrome travando: ligar a aceleração de hardware
**Sintoma:** rolagem e abas do Chrome engasgam; WebGL "não suportado".
**Causa:** o Chrome estava com `hardware_acceleration_mode.enabled=false` (renderização por CPU).
**Correção** (feche o Chrome por completo antes, ⌘Q):
```bash
cp "$HOME/Library/Application Support/Google/Chrome/Local State" "$HOME/Library/Application Support/Google/Chrome/Local State.antes-hwaccel"
python3 - <<'EOF'
import json,os
p=os.path.expanduser('~/Library/Application Support/Google/Chrome/Local State')
d=json.load(open(p)); d.setdefault('hardware_acceleration_mode',{})['enabled']=True
d['hardware_acceleration_mode_previous']=True
json.dump(d,open(p,'w'))
EOF
```
(Ou: Chrome → Ajustes → Sistema → "Usar aceleração gráfica quando disponível".)
**Como desfazer:** feche o Chrome e `cp "…/Local State.antes-hwaccel" "…/Local State"`.
**Resultado:** rolagem de página simples a ~140 fps (mediana 6,9 ms); WebGL2 e WebGPU funcionam.

**O Chrome volta a ficar lento depois de um tempo (volta sozinho para a renderização por software).** Mesmo com a aceleração ligada, se o processo de GPU do Chrome cai umas 3 vezes (aqui acontecia no YouTube e em páginas WebGL pesadas; as duas causas foram corrigidas no item 11), o Chrome desiste da GPU **até ser reiniciado** e passa a rodar com `--use-gl=disabled` / `--disable-gpu-compositing`. Aí toda página fica em ~16 fps (quadros de 62 ms), até um quadrado de 20 px andando numa página em branco. Para conferir:
```bash
ps -Ao command | grep 'type=gpu-process' | grep -v grep | grep -o -E 'gpu-recent-crash-count=[0-9]+|use-gl=disabled'
```
Se aparecer `use-gl=disabled`, é isso. **Correção:** abrir o Chrome sempre com `--disable-gpu-process-crash-limit`, para o processo de GPU reiniciar a cada queda em vez de ser desligado. A opção não aparece em `chrome://flags` (o Chromium a trata como opção de linha de comando/teste e documenta a contingência após 3 quedas em `content/browser/gpu/fallback.md`) e o macOS não tem lugar fixo para flags do Chrome, então o `scripts/chrome-gpu/install.sh` cria um app lançador pequeno (`~/Applications/Chrome (GPU fixa).app`) que abre o Chrome normal com a flag; abra o Chrome por ele (e coloque no Dock). Nada dentro do Chrome.app é alterado. Para desfazer: `scripts/chrome-gpu/uninstall.sh`.
**Medido** (Chrome isolado, perfil temporário, matando o processo de GPU 4 vezes): sem a flag termina em `use-gl=disabled` a 16,8 fps; com a flag continua a 144 fps com a GPU ligada. Um site real com mapa mental pesado foi de 16 para 144 fps parado e 139 fps arrastando, sem alterar o site.

## 4. Abrir apps mais rápido (dylib do Vulkan sem 2.964 "binds" inúteis)
**Sintoma:** todo app que usa Metal demora ~0,5 s a mais para abrir.
**Causa:** `libvulkan_nouveau.dylib` tem 3.014 binds, dos quais 2.964 são símbolos fracos "flat namespace" que
não existem em lugar nenhum. O dyld procura cada um em todas as bibliotecas carregadas.
**Correção:** use o script `scripts/unflat.py` (este repositório). Ele remove só esses binds e reassina.
```bash
D=/Library/GPUBundles/nvmtl
sudo cp -p $D/libvulkan_nouveau.dylib $D/libvulkan_nouveau.dylib.antes-unflat
python3 scripts/unflat.py $D/libvulkan_nouveau.dylib.antes-unflat /tmp/libvulkan_nouveau.dylib # uso: unflat.py entrada saida
xattr -cr /tmp/libvulkan_nouveau.dylib && codesign --force -s - /tmp/libvulkan_nouveau.dylib
sudo cp /tmp/libvulkan_nouveau.dylib $D/libvulkan_nouveau.dylib
```
Reinicie. **Como desfazer:**
```bash
sudo mv /Library/GPUBundles/nvmtl/libvulkan_nouveau.dylib.antes-unflat /Library/GPUBundles/nvmtl/libvulkan_nouveau.dylib
```
e reinicie. **Resultado:** dlopen 205 → 6 ms; Calculadora 750 → 330-470 ms; Safari (init do Metal) 518 → 29 ms.

## 5. Cache de importação de superfícies (menos CPU ao trocar de mesa)
**Sintoma:** trocar de mesa/Mission Control ainda usa CPU para criar texturas a cada quadro.
**Causa:** o WindowServer importa a mesma superfície várias vezes. A chave `NVMTL_SURF_IMPORT_CACHE`
(desligada por padrão, o autor pede que se meça a captura de tela antes) guarda as importações.
**Correção** (reiniciar depois; faça o item 2 antes para existir o bloco "my settings"):
```bash
sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf /Library/GPUBundles/nvmtl/nvrm610.conf.antes-importcache
sudo python3 - <<'EOF'
p='/Library/GPUBundles/nvmtl/nvrm610.conf'
s=open(p).read()
if 'NVMTL_SURF_IMPORT_CACHE' not in s:
    s=s.replace('# --- end my settings ---','NVMTL_SURF_IMPORT_CACHE=1\n# --- end my settings ---')
open(p,'w').write(s)
EOF
```
**Como desfazer:** `sudo cp /Library/GPUBundles/nvmtl/nvrm610.conf.antes-importcache /Library/GPUBundles/nvmtl/nvrm610.conf` e reiniciar.
**Resultado (7 s trocando de mesa):** criar textura 394 → 14 ms; alocar memória 427 → 9 ms; chamadas ao kernel 707 → 41 ms.
**Testes de segurança:** print de tela (⌘⇧3) funciona com o cache ligado. Gravação de tela (⌘⇧5) ainda a confirmar.
Se a captura de tela falhar no seu Mac, desfaça este item.

## 6. Ícones dos apps sumidos na busca do Spotlight (compilar o plugin do driver)
**Sintoma:** no Spotlight (⌘ Espaço) as linhas de aplicativos aparecem sem ícone. Se os ícones aparecem mas ficam recarregando, veja o [item 19](#19-ícones-dos-apps-recarregando-toda-vez-em-aplicativos-e-no-spotlight-índice-de-ícones-antigo).
**Causa (issues #676 e #756 do NullMoth):** o macOS entrega os ícones como textura RGBA16Float com vários
níveis de tamanho (mipmaps). O driver copiava só o nível maior; o Spotlight desenha pequeno e lê níveis
vazios (transparentes). Limpar o cache de ícones e reconstruir o LaunchServices **não** resolve.
**Correção:** o conserto está no código-fonte do driver (fechado em 18/12/2026) mas **não** na versão 3.4.1.
Até sair a próxima versão, compile o plugin (precisa do Xcode instalado):
```bash
# 1) cabeçalhos públicos do Vulkan (só texto)
mkdir -p ~/nvmtl-build && cd ~/nvmtl-build
git clone --depth 1 --branch v1.4.309 https://github.com/KhronosGroup/Vulkan-Headers.git
# 2) fonte do driver (github.com/nullmoth/nvidia-macos-driver), pasta plugin/
cd <pasta do repositório>/plugin
xcrun clang -arch x86_64 -mmacosx-version-min=15.0 -bundle -fobjc-arc -O1 -DNVMTL_RELEASE=1 \
  -Wno-protocol -Wno-incomplete-implementation -Werror=unguarded-availability-new \
  -I$HOME/nvmtl-build/Vulkan-Headers/include -o /tmp/NVMTLDriver \
  NVMTLDevice.m nvmtl_dlss.c dlss/elfhost.c dlss/lnxlibc.c \
  -framework Foundation -framework Metal -framework IOSurface -framework IOKit -framework CoreFoundation -framework MetalFX -liconv
# 3) conferir ANTES de instalar: mesmas bibliotecas e mesmos símbolos do instalado
B=/Library/GPUBundles/NVMTLDriver.bundle/Contents/MacOS/NVMTLDriver
diff <(otool -L $B | tail -n +2 | awk '{print $1}') <(otool -L /tmp/NVMTLDriver | tail -n +2 | awk '{print $1}') && echo bibliotecas iguais
diff <(nm -gU $B | awk '{print $3}' | sort) <(nm -gU /tmp/NVMTLDriver | awk '{print $3}' | sort) && echo simbolos iguais
vtool -show-build /tmp/NVMTLDriver | grep minos     # tem que ser 15.0
strings -a /tmp/NVMTLDriver | grep NVMTL_FLAVOR      # tem que ser release
# 4) BACKUP e instalação
mkdir -p ~/backups-driver
sudo cp -p $B ~/backups-driver/NVMTLDriver.original
sudo cp -Rp /Library/GPUBundles/NVMTLDriver.bundle/Contents/_CodeSignature ~/backups-driver/_CodeSignature.original
sudo cp /tmp/NVMTLDriver $B && sudo chmod 755 $B && sudo chown root:wheel $B
sudo codesign -f -s - /Library/GPUBundles/NVMTLDriver.bundle
sudo codesign --verify --deep --strict /Library/GPUBundles/NVMTLDriver.bundle && echo assinatura OK
```
Reinicie pelo OpenCore.
**Como desfazer** (no macOS; se o Mac não subir, use antes "Start once without NVIDIA driver" no 1401):
```bash
B=/Library/GPUBundles/NVMTLDriver.bundle
sudo cp ~/backups-driver/NVMTLDriver.original $B/Contents/MacOS/NVMTLDriver
sudo rm -rf $B/Contents/_CodeSignature && sudo cp -Rp ~/backups-driver/_CodeSignature.original $B/Contents/_CodeSignature
```
e reinicie. **Resultado:** os ícones dos apps voltaram no Spotlight (confirmado pelo usuário).
**Aviso:** quando sair a versão com o conserto (3.4.2 ou maior), instale pelo app 1401 em vez de compilar.

## 7. Tela de bloqueio piscando/travando (SIGFPE no loginwindow, VFX/AvatarKit)

**Sintoma:** depois de um tempo parado (ou ao bloquear), a tela de bloqueio pisca e nao deixa entrar.
**Causa:** a conta tem um Memoji (atributo `AvatarRepresentation`). O AVTView o desenha com um kernel de compute que o driver recusa, o pipeline fica nil e o loginwindow morre com divisao por zero.
**Correcao:**
```bash
U=$(whoami)
sudo dscl . -read /Users/$U dsAttrTypeNative:AvatarRepresentation | tail -n +2 | tr -d ' \n' | xxd -r -p > ~/AvatarRepresentation.antes.bin   # backup
sudo dscl . -delete /Users/$U dsAttrTypeNative:AvatarRepresentation
```
**Desfazer:** Ajustes > Usuarios e Grupos > foto > Memoji > criar de novo.
**Teste:** Ctrl+Cmd+Q e desbloquear.

## 8. Troca de mesa (Space) congelando o mouse por ~100-300 ms

**Sintoma:** ao trocar de mesa (Dock, gesto, topo do Mission Control) com apps abertos, a animacao e o mouse param por um instante.
**Causa:** o kext NVAccel segura o "lock do acelerador" enquanto espera a GPU terminar de escrever uma superficie (ate 100 ms). A importacao de superficies novas (nvRmApiSurfShare), feita na thread principal do WindowServer, fica na fila atras desse lock. Medido: superficies pequenas levando exatamente ~100 ms cada; `sysctl debug.nvaccel_surface_gpu_timeouts` mostra os estouros.
**Correcao (o proprio autor deixou pronta, desligada):**
```bash
sudo sysctl debug.nvaccel_pageoff_unlocked_wait=1      # vale na hora
```
Para ligar a cada boot, crie `/usr/local/bin/nvaccel-unlocked.sh` (espera o sysctl existir e roda `sysctl -w debug.nvaccel_pageoff_unlocked_wait=1`) e um LaunchDaemon `local.nvaccel-unlocked` com RunAtLoad.
**Desfazer:**
```bash
sudo sysctl debug.nvaccel_pageoff_unlocked_wait=0
sudo launchctl bootout system /Library/LaunchDaemons/local.nvaccel-unlocked.plist
sudo rm /Library/LaunchDaemons/local.nvaccel-unlocked.plist /usr/local/bin/nvaccel-unlocked.sh
```
**Resultado (RTX 3070):** importacao ~200 ms -> ~28 ms no total, sem estouros; sem panico. Aviso: o autor marcou como nao testado em placa; teste no seu sistema.

## 9. Gravação de tela com OBS: use NVENC e desligue a prévia
**Causa:** o OBS grava com o codificador x264 (CPU), e a janela de prévia redesenha o tempo todo (um OBS parado usava ~50% do WindowServer).
**Correção:**
1. Codificador: OBS > Ajustes > Saída > Modo Avançado > Gravação > Codificador "Dynamically Registered avc1 Video Encoder" (o NVENC H.264 do driver).
2. Prévia: com o OBS fechado, ponha `PreviewEnabled=false` em `~/Library/Application Support/obs-studio/user.ini` (copie o arquivo antes).
**Como desfazer:** volte o codificador para x264 / Modo Simples, e `PreviewEnabled=true`.
**Resultado:** CPU do OBS ~110% -> ~66%; WindowServer com o OBS aberto ~50% -> ~31%. Dica: a captura de tela inteira já custa ~35% do WindowServer, então feche o OBS ao assistir vídeos.

## 10. Análise de mídia gastando CPU e disco (Quick Look em vídeo, `mediaanalysisd`)
**Sintoma:** o Quick Look (barra de espaço) em vídeo pesado deixa o mouse com lag; o SSD parece "lento" (~6000 transferências/s com o app Fotos aberto).
**Causa:** o Texto ao Vivo analisa cada quadro do vídeo (processo `mediaanalysisd`) na CPU, porque o Hackintosh não tem Neural Engine (~70% de CPU, pico de 100%).
**Correção:**
1. Ajustes do Sistema > Geral > Idioma e Região > desligue o "Texto ao Vivo".
2. Pare o serviço: `launchctl disable gui/$(id -u)/com.apple.mediaanalysisd` e depois `launchctl bootout gui/$(id -u)/com.apple.mediaanalysisd` (ou saia e entre na conta).
**Como desfazer:** ligue o "Texto ao Vivo" de novo e rode `launchctl enable gui/$(id -u)/com.apple.mediaanalysisd`.
**Efeito:** sem análise automática de fotos e vídeos (Texto ao Vivo em imagens, busca por conteúdo no Fotos).

## 11. Chrome: sites WebGL2 perdendo o contexto (igloo.inc) e GPU caindo em vídeo (duas correções no driver)
Primeiro confira se a aceleração de hardware está ligada (item 3). Os dois problemas abaixo eram defeitos do driver e se
corrigem trocando uma biblioteca de cada vez dentro do pacote do driver. Só para o driver **3.4.1**. Faça backup antes:
```bash
sudo cp -Rp /Library/GPUBundles/NVMTLDriver.bundle ~/NVMTLDriver.bundle.antes-item11
```

**11.1 igloo.inc (e páginas WebGL2 parecidas): "Context Lost", página em branco.**
O log da GPU mostra `channel FAULTED ... FAULT_PDE addr 0x0`. **Causa:** o ANGLE guarda uma textura numa struct local e a passa
para uma função auxiliar; quando ela é longa, o Metal não a embute. O tradutor de shaders do driver então grava um ponteiro
nulo e lê o endereço 0. O `sample()` já era tratado, o `read()` (`texelFetch`) não. (Nossa teoria anterior, do
`fixIndexBuffer` do ANGLE, estava errada.) Relatado em [NullMoth #790](https://github.com/nullmoth/nvidia-macos-driver/issues/790).
**Correção:** [`patches/translator-stored-texture-read.patch`](patches/translator-stored-texture-read.patch) (com testes;
licença LGPL-3.0-or-later, como o tradutor). Quando a tradução normal lê um local nulo, ele traduz de novo com as funções
embutidas. Para compilar (precisa de Rust, usamos 1.98.1):
```bash
git clone https://github.com/nullmoth/nvidia-macos-driver && cd nvidia-macos-driver && git checkout 9b26f25
git apply /caminho/translator-stored-texture-read.patch
cd translator && cargo build --release --manifest-path wrapper/Cargo.toml --target-dir target
```
Instale o `target/release/libnvmtl_translate.dylib` com os comandos do 11.3.
**Resultado:** igloo.inc rolado até o fim a 141-143 fps com 0 quedas (antes caía em toda tentativa). Na suíte de testes do
tradutor, os mesmos 5 testes falham antes e depois; shaders sem o defeito saem idênticos byte a byte.

**11.2 O processo de GPU do Chrome cai poucos segundos depois de um vídeo começar (YouTube, VP9/AV1), `exit_code=5`.**
**Causa:** o decodificador de vídeo do driver entrega ao Chrome quadros sem IOSurface.
[NullMoth #772](https://github.com/nullmoth/nvidia-macos-driver/issues/772), já corrigido no código pelo
[PR #774](https://github.com/nullmoth/nvidia-macos-driver/pull/774), ainda sem versão publicada.
**Correção:** compile o `libnvencvt.dylib` do código da sua versão instalada mais o PR #774 (umas 10 linhas em
`vendor/nvenc/vt/nvencvt_dec.c`), com a mesma linha de compilação do `build/build_nvencvt.sh`, e instale como no 11.3.
**Resultado:** YouTube no Chrome comum, sem flags: 2 quedas em 26 s antes, 0 depois; 4K60 AV1 decodificado pela placa
(1456 quadros, 35 perdidos). Quando sair uma versão com o PR #774, pule isto.

**11.3 Instalar** (copie como arquivo novo e renomeie, para os programas abertos continuarem com o antigo):
```bash
B=/Library/GPUBundles/NVMTLDriver.bundle
NOVO=/caminho/da/biblioteca/nova.dylib   # libnvmtl_translate.dylib ou libnvencvt.dylib
F="$B/Contents/MacOS/$(basename "$NOVO")"
sudo cp "$NOVO" "$F.novo" && sudo chown root:wheel "$F.novo" && sudo chmod 755 "$F.novo" && sudo mv "$F.novo" "$F"
sudo codesign -f -s - $B && codesign --verify --strict $B && echo assinatura OK
```
Reabra o Chrome (saia da sessão para o WindowServer usar o tradutor novo).
**Como desfazer:**
```bash
sudo mv /Library/GPUBundles/NVMTLDriver.bundle ~/NVMTLDriver.bundle.substituido
sudo cp -Rp ~/NVMTLDriver.bundle.antes-item11 /Library/GPUBundles/NVMTLDriver.bundle
```
**Sites pesados que engasgam ao rolar (landonorris.com):** era o item 20.

## 12. Boot travando em `NVRM-xnu: bar1: placing BAR1` (o maior problema; resolvido bloqueando o NVMe do Windows no macOS)
**Sintoma:** so ~30% dos boots chegavam ao desktop. Os outros paravam em pontos aleatorios, o mais comum em `placing BAR1 8192 MB` (tela parada; o Caps Lock acende e apaga, ou seja, o sistema esta fora do macOS). Nao e o Resizable BAR ausente (isso ja estava certo: VBIOS atualizada, Above 4G e Re-Size BAR ligados).
**Causa (hipotese forte, nao totalmente isolada):** o macOS lendo o disco NVMe do Windows durante o boot. Nao era overclock nem memoria: o travamento continuou com o DOCP desligado e, depois do bloqueio abaixo, nunca mais apareceu, mesmo com o DOCP LIGADO (RAM 3200 MHz).
**Correcao** (OpenCore, no pendrive; faca backup do `config.plist` antes):
1. `Kernel > Block`: adicionar `com.apple.iokit.IONVMeFamily` com `Strategy = Exclude`, `Enabled = true`.
2. `Kernel > Add`: desligar (`Enabled = false`) o `NVMeFix.kext`.
3. BIOS (ajuda, nao foi isolado o quanto): Global C-state = Disabled; Power Supply Idle Control = Typical Current Idle.
**Consequencia:** o disco do Windows deixa de aparecer no macOS (o Windows nao e afetado). Isso e o preco.
**Desfazer:** restaurar o backup do `config.plist` (ou remover o Block e religar o `NVMeFix.kext`). O travamento no BAR1 tende a voltar.
**Resultado:** de ~30% de boots bons para 4-5 boots seguidos bons, e estavel desde entao.
**Nao funcionou (nao repita):** `ResizeAppleGpuBars = -1` (piora: trava antes, em `PCI configuration begin`); boot-arg `-nvrmsmallbar`; reset de NVRAM.
**Nao isolado:** qual das 3 mudancas deu o ganho, e se a causa e o Fast Startup do Windows, o firmware do SSD ou o NVMeFix. Se for testar, desligue o Fast Startup do Windows e mude UMA coisa por vez.

## 13. DOCP/XMP na BIOS (RAM de 2400 para 3200 MHz)
**Sintoma:** RAM rodando abaixo do que o kit suporta. **Correcao:** BIOS > ligar DOCP (perfil 3200). **Resultado medido (4 pentes, Ryzen 5 3600):** leitura 1 thread 12,3 -> 25,7 GB/s; total ~25 -> ~39 GB/s. Sem panic e sem travar no BAR1. **Desfazer:** desligar o DOCP ou "Load Optimized Defaults" (depois confira de novo Above 4G, Resizable BAR, CSM desligado). Se a BIOS nao der video: Clear CMOS. Antes do DOCP, um panic de ~4 s no logd tinha sido atribuido a memoria com overclock; nao reapareceu.

## 14. Ligar o TRIM em um SSD SATA genérico
O macOS mostra "TRIM Support: No" em SSDs que nao reconhece. `sudo trimforce enable` liga o TRIM e **reinicia o Mac sozinho**. Ganho: o SSD mantem a velocidade de escrita com o tempo. Risco pequeno: firmware ruim de SSD barato pode dar problema; confira relatos do seu modelo antes. **Desfazer:** `sudo trimforce disable`.

## 15. Testado e DESCARTADO (para nao perder tempo)
- **VRR/FreeSync** (`nvfbvrr=1`): desfeito, nao ajuda.
- **Patch PAT "Shaneee"** no macOS 26 com este driver: o driver não inicia (`RmInitAdapter`). Use o do item 20.
- **Limpeza de VRAM mais rápida no kext `NVRMFB`** (write-combining) e **compilar o plugin Metal com `-O2`**: sem ganho mensurável antes do item 20.
- **Upload assincrono de superficie** (`NVMTL_ASYNC_SURFACE_UPLOAD=1`) e **boost da GPU em `hold`** (`NVRM_610_BOOST=hold`): sem ganho comprovado no WindowServer (o teste inicial estava errado; nao concluido). Nao mantidos.
- **`NVRM_EVENT_WAIT=1`** no Chrome: sem ganho claro; a variacao entre medicoes (2,5% a 15% de quadros lentos) e maior que a diferenca entre variantes.
- **Flags do Chrome** (`--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy`): pioraram.
- **Chrome `--disable-features=SkiaGraphite` e `--use-angle=gl`**: parecem um grande ganho no medidor de fps (rolar um site WebGL pesado de 96 para 118 fps), mas a página **não desenha nada** (tela em branco). Confira sempre uma captura de tela, não só o fps. Inutilizável.
- **Flags de raster/canvas do Chrome** (`--disable-gpu-rasterization`, `--disable-accelerated-2d-canvas`, `--num-raster-threads=8`, `--disable-zero-copy`) e variáveis do driver para o Chrome (`NVMTL_ASYNC_TEX_UPLOAD`, `NVMTL_GSUB_INFLIGHT=2/4`, `NVMTL_PRESENT_INLINE`, `NVMTL_ASYNC_COMMIT`, `NVRM_610_BOOST=hold`): sem mudança ao rolar um site WebGL pesado (tudo dentro do ruído, ~95-105 fps). O limite é a thread principal do processo de GPU do Chrome (`CrGpuMain`, ~100% ocupada: composição do quadro + WebGL + raster, ~1500 envios à GPU por segundo a 0,15-0,3 ms cada no driver). Medido com Chrome isolado + trace do Chrome pelo DevTools (`Tracing.start`).
- **Remover argumentos AMFI** e **trocar o Wi-Fi para `itlwm`**: nao fazer (o ForbiddenItlwm funciona).
- **Metodo de teste correto da troca de mesa pelo topo:** abrir o Mission Control e CLICAR nas miniaturas das mesas no topo (nao arrastar de lado, nem alternar ctrl+seta), contando os quadros por segundo do WindowServer (`debug.nvaccel_iop_flips`).
- **AMDZenHV para o Docker Desktop:** ele sobe o emulador Android (o item 17 antes desta mudança), mas a VM do Docker Desktop nunca inicia (0% de CPU, console vazio); o motor HyperKit do Docker recusa `AuthenticAMD`. O AMDHV roda os dois. Não habilite os dois kexts.
- **Emulador `-gpu host` com os arquivos originais do SDK:** trava (conflito de LLVM) ou mostra janela preta; `-gpu host -feature -Vulkan` tira a trava, mas o guest fica offline. Resolvido pelos três passos do item 17.
- **Boot-arg `amdhv_asid=0`, Docker rodando ao mesmo tempo, boots que dependem do uptime, corrida de reset no kext** (tudo testado enquanto buscávamos a falha do boot com 4 núcleos): nada disso era a causa. A causa era a numeração dos vCPUs (item 17).
- **Dar nome às threads dos vCPUs para ordená-las** (`pthread_getname_np` em `hv_vcpu_create`): as threads do QEMU ainda não têm nome nesse momento. Ordenar pelo endereço da thread funciona.

## 16. Problemas conhecidos: o que testamos, o que tentamos e o que continua sem solução
Salvo os marcados como RESOLVIDO, estes problemas **não estão resolvidos**. Cada um mostra o que foi medido e o que foi tentado, para você não repetir. Ideias e resultados são bem-vindos.

**16.1 (RESOLVIDO, item 11.1) O igloo.inc perde o contexto WebGL.** A causa estava no tradutor de shaders do driver.

**16.2 (RESOLVIDO, item 20) O Chrome engasga em sites WebGL pesados (landonorris.com).** A causa era o write-combining desligado.

**16.3 Trocar de mesa pelo topo do Mission Control melhorou, mas não chega a 144 fps.** Medi cerca de 65-75 quadros/s com poucos apps abertos (meta 144), com soluços de 20-40 ms. Um perfil de 13 s mostrou ~60% do tempo no CoreAnimation da Apple, na CPU (uma thread do Ryzen 3600), e ~40% no driver.
- Tentado: o sysctl (item 8, grande melhora na troca pelo Dock), host pages share (item 2), cache de importação (item 5), DOCP 3200 MHz (sem efeito nisso, e sem prejuízo). "Reduzir movimento" melhorou a mediana mas causou uma trava de 928 ms, e foi desfeito.
- Não resolvido: o custo que sobra é principalmente código da Apple na CPU, mais o envio síncrono do driver para as superfícies do WindowServer.

**16.4 Não está totalmente provado por que o travamento no BAR1 parou.** Bloquear o NVMe resolveu (item 12), mas não isolamos qual das três mudanças (bloqueio do NVMe, Global C-state desligado, ajuste de ociosidade da fonte) foi, nem se a causa real é o Fast Startup do Windows, o firmware do SSD ou o NVMeFix.

**16.5 Testes inconclusivos.** `NVMTL_ASYNC_SURFACE_UPLOAD=1` e `NVRM_610_BOOST=hold` no WindowServer. O primeiro teste de troca de mesa estava errado (não clicava nas mesas da barra do topo), então a conclusão foi retirada. O método válido está no item 15. Para refazer, é preciso um reboot por variante.

**16.6 O NVMe do Windows fica invisível no macOS.** É o preço da correção do item 12. Enquanto o bloqueio estiver ligado, não dá para ler arquivos do Windows pelo macOS.

**16.7 Hackintosh não tem Neural Engine.** Recursos que o usam caem para a CPU: a análise do Texto ao Vivo (`mediaanalysisd`) e o Quick Look em vídeo. Desligamos os dois (item 10). Não há correção de GPU/driver para isso.

**16.8 O Espelhamento do iPhone não funciona.** O app pede a senha do Mac e depois mostra "Não foi possível conectar ao iPhone". Wi-Fi, Bluetooth, AirDrop, Instant Hotspot e Handoff funcionam (item 1) e a interface AWDL está ativa, então os links de rádio estão bons.
- Tentamos: conferir o Bluetooth ligado no iPhone (consertou a Continuidade, não o Espelhamento); AirportItlwm e depois ForbiddenItlwm (o AirDrop funciona, o Espelhamento continua falhando; o projeto ForbiddenItlwm tem uma issue aberta sobre Screen Mirroring).
- Contorno conhecido, que não usamos: o projeto da comunidade **Mirra** (`eiyuumiru/Mirra`) faz o Espelhamento funcionar em Hackintosh, mas precisa de um **segundo iPhone com jailbreak** como "ponte" para a parte de criptografia que o chip T2 faria, SIP parcialmente desligado e AWDL funcionando. Não temos iPhone com jailbreak, então não testamos.
- Causa provável (não provada): o recurso precisa de hardware Apple (T2/Secure Enclave) que o Hackintosh não tem.
- Status: sem solução.

**16.9 O Photo Booth mostra imagem preta com a Câmera de Continuidade.** O FaceTime, o OBS e o Chrome mostram a câmera do iPhone (item 1), mas o Photo Booth só mostra preto.
- Medido: o Photo Booth inicia o stream (o agente recebe ~30 quadros/s), mas o próprio Core Image dele falha ao desenhar: cerca de 490 erros `-[CIContext(CIRenderDestination) _startTaskToRender:...] The destination is nil`.
- Descartado: a câmera e a rede (outros apps funcionam), a correção do decodificador e o OpenGL (um contexto OpenGL sobre Metal, um contexto Core Image sobre ele e texturas IOSurface em BGRA, `2vuy` e `yuvs` funcionam num programa de teste). Os quadros são `2vuy` 1920x1080 com IOSurface, o que é normal.
- Status: sem solução; parece um problema de renderização dentro do Photo Booth nesta pilha de GPU. Baixa prioridade, pois os outros apps funcionam.

## 17. Virtualização num AMD Ryzen (Hypervisor.framework com AMDHV; emulador Android com GPU e todos os núcleos)
**Sintoma:** o emulador Android falha com `HVF error: HV_ERROR` (em modo software, `-accel off`, fica inutilizável) e o Docker Desktop não consegue iniciar a VM. **Causa:** em CPUs AMD o macOS informa `kern.hv_support: 0`, porque o Hypervisor.framework da Apple só suporta Intel VT-x.
**Correção:** o kext **AMDHV 0.7.2** ([nofendian17/amdhv](https://github.com/nofendian17/amdhv), MIT) implementa AMD-V (SVM) com paginação aninhada por trás do Hypervisor.framework sem modificação. Ele substituiu o AMDZenHV neste guia (veja o item 15: o AMDZenHV sobe o emulador, mas a VM do Docker Desktop nunca inicia).
1. Na BIOS, ligue **SVM Mode**.
2. Compile o kext (`make kext` no projeto; precisa das ferramentas de linha de comando do Xcode) e copie `AMDHV.kext` para `EFI/OC/Kexts/`.
3. No `config.plist`, adicione uma entrada em Kernel > Add: `BundlePath` `AMDHV.kext`, `ExecutablePath` `Contents/MacOS/AMDHV`, `PlistPath` `Contents/Info.plist`, `Arch` `x86_64`, `Enabled` true. Se você tinha o AMDZenHV, coloque `Enabled` false nele: os dois não funcionam juntos.
4. Adicione os boot-args `amdhv_enable_svm=1 amdhv_hv=1`.
5. Reinicie e confira: `sysctl kern.hv_support` deve mostrar `1`, e `sudo build/amd-info` deve mostrar o SVM ativo em todas as CPUs. Abra o Docker ou o emulador só depois que o boot terminar.
Teste antes por um pendrive separado, com EFI próprio, e mantenha um EFI sem o kext: um bug no kernel é um panic.

**Docker Desktop:** funciona com este mesmo kext e sem mais nenhuma mudança; ele tem um item próprio, [18. Docker Desktop num Hackintosh com AMD Ryzen](#18-docker-desktop-num-hackintosh-com-amd-ryzen).

**Emulador Android com a GPU do host e todos os núcleos.** Com o AMDHV o emulador sobe em modo hardware, mas aparecem três problemas quando você quer a GPU RTX (`-gpu host`) em vez do renderizador por software, que é lento. Os três se resolvem sem mexer no kext:
- **Trava ao iniciar (o emulador é derrubado após ~50 s).** O emulador carrega `lib64/vulkan/libLLVM.dylib` (LLVM 21, usado pelo Vulkan por software) no mesmo processo em que o driver NVIDIA carrega o LLVM da própria Apple. Os dois registram as mesmas opções de linha de comando do LLVM e a thread principal fica em loop em `llvm::cl::AddLiteralOption`. Correção: `mv ~/Library/Android/sdk/emulator/lib64/vulkan/libLLVM.dylib libLLVM.dylib.off` (rode dentro dessa pasta). Os modos de Vulkan por software deixam de funcionar; o `-gpu swiftshader_indirect` não precisa desse arquivo. Atualizar o emulador no SDK Manager pode trazer o arquivo de volta: repita o `mv`.
- **A janela do emulador fica preta** embora o guest rode (`adb exec-out screencap` sai normal). As texturas do guest estão certas; o shader que o gfxstream usa para desenhá-las na janela sai preto neste driver (e o primeiro draw devolve `GL_INVALID_OPERATION`). O hook [`scripts/android-emulator/window-blit.c`](scripts/android-emulator/window-blit.c) troca só essa chamada de desenho por um `glBlitFramebuffer` da mesma textura. Medido no guest ao rolar o launcher: quadro mediano de 22 ms com a GPU e o hook, contra 150 ms com `swiftshader_indirect`; a janela também fica visivelmente mais fluida.
- **Com 4 ou mais núcleos o boot falha cerca de 4 vezes em 5** (o adb fica `offline` e o log mostra `Unimplemented handler`); com 1 ou 2 núcleos sempre funciona. O traço do próprio kext mostrou que, nos boots ruins, o BIOS rodava num vCPU diferente do vCPU 0. O kext numera os vCPUs na ordem em que as threads do QEMU chamam `hv_vcpu_create`, e as threads disputam essa ordem. O hook [`scripts/android-emulator/vcpu-order.c`](scripts/android-emulator/vcpu-order.c) faz essa chamada na ordem de criação das threads (ordena as threads pelo endereço; é uma suposição que confirmamos só pelo resultado). Resultado: 8 boots em 8 com 4 núcleos (antes, cerca de 1 em 5), e `adb shell nproc` mostra 4.
Use os dois hooks pelo script [`scripts/android-emulator/run-emulator.sh`](scripts/android-emulator/run-emulator.sh) (`./run-emulator.sh <nome do AVD>`; ele compila as duas dylibs na primeira vez e lê o número de núcleos do AVD). Feche o emulador com `adb emu kill`; não use `pkill` (deixa um diálogo de crash que bloqueia o próximo boot) e, se um emulador travado não responder, use `kill -9` no pid dele.

**Resultado medido (Ryzen 5 3600, macOS 26.7.4):** `kern.hv_support` de 0 para 1; o Docker Desktop roda; o emulador Android (Pixel, Android 36, x86_64) sobe em cerca de 60 s com a RTX 3070 (`GLES: NVIDIA GeForce RTX 3070 (NVMTL over NVK)`), 4 núcleos e janela visível.
**Como desfazer:** coloque a entrada do AMDHV com `Enabled` false (ou restaure o `config.plist` anterior), remova os boot-args e reinicie; renomeie `libLLVM.dylib.off` de volta.
**Pontos em aberto:** não sabemos por que o shader do gfxstream sai preto no driver NVMTL (o blit é contorno, não correção), e a ordenação por endereço de thread do `vcpu-order.c` é uma suposição não provada. Veja também o item 15.

## 18. Docker Desktop num Hackintosh com AMD Ryzen
**Sintoma:** o Docker Desktop instala e abre, mas o motor nunca fica pronto: com o Virtualization.framework da Apple a VM Linux não inicia (0% de CPU, console vazio, a API não responde), e o motor antigo HyperKit para com `Unknown cpu vendor "AuthenticAMD"` (o HyperKit só aceita Intel). **Causa:** o Docker Desktop roda a VM Linux pela virtualização do macOS, e numa CPU AMD o macOS informa `kern.hv_support: 0`. É o mesmo limite do item 17; o Docker não precisa de mais nada dele.
**Correção:** carregue o kext **AMDHV** (passos 1 a 5 do [item 17](#17-virtualização-num-amd-ryzen-hypervisorframework-com-amdhv-emulador-android-com-gpu-e-todos-os-núcleos): SVM Mode na BIOS, kext em `EFI/OC/Kexts`, entrada no `config.plist`, boot-args `amdhv_enable_svm=1 amdhv_hv=1`). Depois disso o Docker Desktop não precisa de nenhum ajuste. Você **não** precisa das partes do emulador Android do item 17 (`libLLVM`, `window-blit`, `vcpu-order`): elas são só para o emulador.
**Passos:**
1. Faça os passos 1 a 5 do item 17 e confirme que `sysctl kern.hv_support` mostra `1`.
2. Instale o Docker Desktop para Mac (a versão Intel/x86_64; usamos a 4.103) e abra-o **depois** que o boot terminar. Deixe o motor padrão (Virtualization.framework).
3. Teste: `docker run --rm hello-world`, depois `docker run --rm --platform linux/amd64 alpine uname -m` (deve mostrar `x86_64`) e, se quiser, `docker run --rm -d -p 8080:80 nginx` seguido de `curl -sI http://localhost:8080` (HTTP 200).
**Resultado medido (Ryzen 5 3600, macOS 26.7.4, Docker Desktop 4.103, servidor 29.10.2):** o motor fica pronto cerca de 5 s depois de abrir o Docker, e os três testes passam. Ele também roda ao mesmo tempo que o emulador Android.
**Testado e descartado:** o AMDZenHV (o kext usado antes do AMDHV no item 17) não serve para o Docker: a VM nunca inicia. Não habilite os dois kexts. O motor HyperKit do Docker não funciona em AMD.
**Não testado:** Docker num Hackintosh com imagens para Apple silicon (`linux/arm64`), alternativas ao Docker (colima, Kiri) e outras versões do Docker Desktop. Se o Docker não iniciar, confira primeiro `sysctl kern.hv_support`: precisa ser `1`.
**Como desfazer:** igual ao item 17 (desligue a entrada do AMDHV e os boot-args, reinicie). O Docker Desktop deixa de funcionar, porque não tem motor compatível com AMD.

## 19. Ícones dos apps recarregando toda vez em Aplicativos e no Spotlight (índice de ícones antigo)
**Sintoma:** os ícones aparecem, mas a janela Aplicativos (e o Spotlight) desenha todos de novo, um por um, várias vezes, em vez de carregar uma vez só. É diferente do item 6, em que os ícones somem.
**Causa:** o macOS guarda os ícones já desenhados num cache com um arquivo de índice (`store.index`). Na nossa máquina esse índice foi apagado e recriado com o Spotlight aberto, e o Spotlight continuou usando o apagado. Ele não achava nada ali e pedia todos os ícones ao serviço de ícones (`iconservicesagent`); sempre que a lista de apps instalados tinha mudado (instalar, atualizar ou compilar um app), o serviço redesenhava todos. Um processo com o índice atual simplesmente reaproveita os ícones guardados. Isso é código do macOS, não do driver NVIDIA.
**Conferir:** os dois números precisam ser iguais. Se forem diferentes, o Spotlight está num índice antigo:
```bash
I="$(getconf DARWIN_USER_CACHE_DIR)com.apple.iconservices/store.index"
echo "atual: $(stat -f %i "$I")"
echo "Spotlight: $(lsof -p "$(pgrep -x Spotlight)" 2>/dev/null | awk '/store\.index/{print $(NF-1)}')"
```
**Correção:** reinicie só o Spotlight. Ele volta sozinho; não precisa reiniciar o Mac nem sair da sessão, e nada é apagado:
```bash
killall Spotlight
```
**Resultado medido (janela Aplicativos, logo após uma mudança na lista de apps):** ícones rejeitados e redesenhados 78 -> 0. Uma foto da tela cerca de 0,7 s depois de abrir a janela mostrou todos os ícones visíveis prontos. Confirmado pelo usuário.
**Pode voltar:** não sabemos o que apagou o índice. Se os ícones voltarem a recarregar, faça a conferência e a correção de novo.
**Se você compila apps no Xcode:** as compilações para Mac se registram como apps instalados, e cada uma muda a lista de apps (cerca de 100 vezes num dia aqui). Dar à pasta de compilação um nome como `algo.noindex` impede o Spotlight de indexá-la e reduz bastante isso (alguns registros ainda acontecem).
**Testado e descartado:** mudar o driver para desenhar os ícones mais rápido: só o primeiro desenho depois que o serviço de ícones inicia melhorou (4,7 -> 3,1 s), e depois disso nada mudou. Desfeito, porque não atacava a causa.
**Como desfazer:** nada a desfazer; nenhum arquivo ou ajuste é alterado.

## 20. O Mac todo e o Chrome engasgam: o write-combining está desligado (patch de kernel AMD)
**Somente placas NVIDIA. Com Radeon isto trava a GPU.** Teste num pendrive reserva e guarde uma EFI que funciona.

**Sintoma:** tudo um pouco pesado: rolar sites pesados no Chrome, abrir janelas. Uma superfície 2560x1440 nova levava 20 ms.
**Causa:** o patch de kernel do OpenCore `Algrey / Zormeister | _mtrr_update_action | Fix PAT | 15.0+` deixa a posição 6 da
tabela PAT sem cache (UC-). O macOS usa essa posição para write-combining, então todo mapeamento write-combining do Mac
ficava sem cache: a CPU escrevia na placa de 8 em 8 bytes.
**Correção (dois patches de kernel):**
1. Posição 6 do PAT = write-combining: um byte no valor Replace
   (`89c0b806010700ba060107000f309090` -> `89c0b806010700ba060101000f309090`), como proposto no
   [AMD_Vanilla PR #216](https://github.com/AMD-OSX/AMD_Vanilla/pull/216).
2. **Não use só o patch 1.** Com ele, a GPU lia cerca de 6,7% de pixels errados (antigos) em IOSurfaces na RAM que pedem
   write-combine. O segundo patch, em `com.apple.iokit.IOSurface` (`IOSurface::parse_properties`), cria essas superfícies no
   modo normal, coerente. Os outros modos de cache não mudam.

O [`scripts/pat-wc/pat-wc.py`](scripts/pat-wc/pat-wc.py) aplica os dois no `config.plist` que você indicar e guarda um backup:
```bash
python3 scripts/pat-wc/pat-wc.py /Volumes/SEU-PENDRIVE/EFI/OC/config.plist
```
Reinicie por essa EFI.

| Medido (Ryzen 5 3600, RTX 3070, macOS 26.7.4) | Antes | Depois |
|---|---|---|
| Superfície 2560x1440 nova | 20,3 ms | 2,1 ms |
| Rolagem do landonorris.com no Chrome | 99 fps | 128 fps |
| 1% de quadros mais lentos nesse site | ~28 ms | ~16 ms |
| Quadros acima de 16,7 ms, mesma rolagem | ~97 | ~11 |

Um teste de integridade de pixels em IOSurfaces e buffers Metal deu 0 erros, sem falha da GPU. Está em uso diário desde
24/12/2026, ou seja, é recente: o patch 2 cobre as IOSurfaces, e outro driver que use RAM write-combining fora delas não
está descartado. Verificado só no macOS build 25G429 (os padrões de bytes mudam entre versões).
**Como desfazer:** copie o `config.plist.before-pat-wc` de volta sobre o `config.plist` (pelo macOS, outro sistema ou outro pendrive).

## 21. Mac lento com o simulador de iPhone aberto (papel de parede caindo em laço)
**Sintoma:** o Mac e o Chrome ficam lentos e o `ReportCrash` usa quase um núcleo da CPU.
**Causa:** o papel de parede padrão do iOS 26 no simulador do Xcode (`MercuryPosterExtension`) cai a cada ~2 s aqui, e o macOS
analisa cada queda.
**Correção:** no simulador: bloqueie a tela, toque longo, **+**, **Cor**, adicione e defina como papel de parede.
**Resultado:** ReportCrash de 81% -> 0% de CPU; o mesmo teste de rolagem no Chrome foi de ~89 para ~97 fps (medido antes do item 20).
Um simulador novo ou apagado volta ao papel padrão: troque de novo.
**Como desfazer:** escolha o papel original na galeria do simulador.

## Créditos
Este guia só documenta como configuramos tudo e o que medimos. O trabalho difícil foi feito por outras pessoas:
- **[ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm)** e **BTLEAdvFixup** (AWDL, AirDrop, Instant Hotspot e Câmera de Continuidade com Wi-Fi Intel), por `retropineaple` e colaboradores. GPL-2.0.
- **[itlwm / AirportItlwm](https://github.com/OpenIntelWireless/itlwm)** da OpenIntelWireless, e o fork do AirportItlwm de [laobamac](https://github.com/laobamac/itlwm). GPL-2.0.
- **[IntelBluetoothFirmware](https://github.com/OpenIntelWireless/IntelBluetoothFirmware)** (OpenIntelWireless) e **[Lilu](https://github.com/acidanthera/Lilu)** (Acidanthera).
- **[AMDHV](https://github.com/nofendian17/amdhv)** por nofendian17, MIT (AMD-V para o Hypervisor.framework, item 17), e **[AMDZenHV (AMDZen)](https://github.com/Dino-VN/AMDZen)** por Dino-VN, o primeiro kext que testamos (sobe o emulador, mas não o Docker).
- **[AMD_Vanilla](https://github.com/AMD-OSX/AMD_Vanilla)** e o autor do PR #216 (o byte do write-combining no PAT, item 20).
- **[metal2vulkan](https://github.com/steelbrain/metal2vulkan)** de Anees Iqbal, base do tradutor de shaders do driver (item 11.1).
- **[Driver NVIDIA do NullMoth](https://github.com/nullmoth/nvidia-macos-driver)** (veja o início deste guia).

## Licença
Este guia e os scripts de `scripts/` usam a licença [CC BY 4.0](LICENSE). O arquivo de `patches/` altera o tradutor, que é LGPL-3.0-or-later, e mantém essa licença. Você pode copiar e adaptar, desde que dê o crédito. O driver do NullMoth **não** faz parte deste repositório e mantém a licença dele.
