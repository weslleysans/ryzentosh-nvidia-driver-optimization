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
| GPU | NVIDIA RTX 3070 |
| RAM | 4x8 GB DDR4 (DOCP 3200 MHz) |
| Boot | OpenCore |
| Monitor | 1080p @ 144 Hz |


## Como usar este guia
Testado em: macOS Tahoe 26.7.4, driver NullMoth 3.4.1, RTX 3070, Ryzen 5 3600, OpenCore.
Cada item tem: sintoma, causa, correção, **como desfazer** e resultado medido.
Faça UM item por vez, reinicie quando o item pedir, e teste antes de seguir.
Todo comando `sudo` abaixo pode ser colado no Terminal. Antes de mexer, faça backup (já está nos comandos).
Regras de segurança:
- Nunca apague nem formate o disco do Windows.
- Se o Mac não subir depois de um item: no menu do OpenCore (pendrive 1401) escolha
  "Start once without NVIDIA driver", e depois aplique o "Como desfazer" do item.
- Uma atualização do driver pelo app 1401 sobrescreve os itens 2, 3 e 6. Reaplique depois.

## Índice
1. [Rede: Wi-Fi e Bluetooth (Intel AX200), Handoff e Continuidade](#1-rede-wi-fi-e-bluetooth-intel-ax200-handoff-e-continuidade)
2. [Chrome travando: ligar a aceleração de hardware](#2-chrome-travando-ligar-a-aceleração-de-hardware)
3. [Abrir apps mais rápido (dylib do Vulkan sem 2.964 "binds" inúteis)](#3-abrir-apps-mais-rápido-dylib-do-vulkan-sem-2964-binds-inúteis)
4. [Sem protetor de tela (evita travar a tela de bloqueio)](#4-sem-protetor-de-tela-evita-travar-a-tela-de-bloqueio)
5. [Cache de importação de superfícies (menos CPU ao trocar de mesa)](#5-cache-de-importação-de-superfícies-menos-cpu-ao-trocar-de-mesa)
6. [Ícones dos apps sumidos na busca do Spotlight (compilar o plugin do driver)](#6-ícones-dos-apps-sumidos-na-busca-do-spotlight-compilar-o-plugin-do-driver)
7. [Avisos gerais](#7-avisos-gerais)
8. [Tela de bloqueio piscando/travando (SIGFPE no loginwindow, VFX/AvatarKit)](#8-tela-de-bloqueio-piscandotravando-sigfpe-no-loginwindow-vfxavatarkit)
9. [Troca de mesa (Space) congelando o mouse por ~100-300 ms](#9-troca-de-mesa-space-congelando-o-mouse-por-100-300-ms)
10. [Gravacao de tela com OBS deixando o sistema lento](#10-gravacao-de-tela-com-obs-deixando-o-sistema-lento)
11. [Quick Look (barra de espaco) em video pesado, mouse com lag](#11-quick-look-barra-de-espaco-em-video-pesado-mouse-com-lag)
12. [Chrome: paginas WebGL pesadas](#12-chrome-paginas-webgl-pesadas)
13. [Boot travando em `NVRM-xnu: bar1: placing BAR1` (O MAIOR PROBLEMA; resolvido bloqueando o NVMe do Windows no macOS)](#13-boot-travando-em-nvrm-xnu-bar1-placing-bar1-o-maior-problema-resolvido-bloqueando-o-nvme-do-windows-no-macos)
14. [DOCP/XMP na BIOS (RAM de 2400 para 3200 MHz)](#14-docpxmp-na-bios-ram-de-2400-para-3200-mhz)
15. [Parar o `mediaanalysisd` (analise de fotos martelando o disco e a CPU)](#15-parar-o-mediaanalysisd-analise-de-fotos-martelando-o-disco-e-a-cpu)
16. [OBS: desligar a previa](#16-obs-desligar-a-previa)
17. [Tempo do menu do OpenCore (5 -> 10 s)](#17-tempo-do-menu-do-opencore-5---10-s)
18. [TRIM no SSD SATA (APLICADO e conferido: TRIM Support = Yes)](#18-trim-no-ssd-sata-aplicado-e-conferido-trim-support--yes)
19. [Testado e DESCARTADO (para nao perder tempo)](#19-testado-e-descartado-para-nao-perder-tempo)
20. [Chrome em sites WebGL pesados (ex.: landonorris.com)](#20-chrome-em-sites-webgl-pesados-ex-landonorriscom)
21. [Mission Control, trocar de mesa e janelas com CPU alta (WindowServer)](#21-mission-control-trocar-de-mesa-e-janelas-com-cpu-alta-windowserver)
22. [Problemas conhecidos: o que testamos, o que tentamos e o que continua sem solução](#22-problemas-conhecidos-o-que-testamos-o-que-tentamos-e-o-que-continua-sem-solução)

---

## 1. Rede: Wi-Fi e Bluetooth (Intel AX200), Handoff e Continuidade
**Hardware:** ASUS TUF B550M-PLUS (WI-FI): Intel AX200 (Wi-Fi 6 + Bluetooth) e Realtek 2.5GbE. O cabo (Realtek, `RTL812xLucy.kext`) funciona de cara. **O Wi-Fi NÃO funciona com o método padrão.** Aqui está tudo o que tentamos.

| O que tentamos | Resultado |
|---|---|
| `itlwm.kext` 2.3.0 (o que vem no EFI do 1401 do NullMoth) | **Kernel panic na rede** (`soreceive`). Mantido desligado (`Enabled = false`). |
| `itlwm` 2.3.0 recompilado com a correção do double free (PR #1078 do OpenIntelWireless/itlwm) + o app HeliPort | **O Mac parou de iniciar** (travou logo depois da linha `placing BAR1`). Desfeito. Depois vimos o mesmo tipo de panic em boots anteriores a essa tentativa, então pode não ter sido a única causa, mas não repita. |
| **AirportItlwm 2.4.0-alpha** (`laobamac/itlwm`, release `v2.4.0-alpha`) + boot-arg `itlwm_he=1`, `itlwm.kext` desligado | **FUNCIONOU.** A primeira tentativa foi desfeita durante uma fase de panics sem relação (item 13 e o overclock); a segunda funcionou e ficou. |
| ForbiddenItlwm 0.8.0-alpha.1 (`retropineaple/ForbiddenItlwm`) + BTLEAdvFixup 0.9.14 + `-btleadv` | Preparado e **desfeito antes do primeiro boot**: o único ganho era o AirDrop, e ele mexe no Bluetooth (há issues abertas sobre fones, mouse BLE e bluetoothd). Decisão: ficar com o AirportItlwm. |

**O que funciona (AirportItlwm):**
1. Baixe a release do AirportItlwm para Tahoe na página de releases do projeto e confira o SHA-256 com o publicado lá.
2. Copie `AirportItlwm.kext` para `EFI/OC/Kexts/`.
3. No `config.plist`: `Kernel > Add`, adicione `AirportItlwm.kext` com `Enabled = true` e `MinKernel = 25.0.0` (só Tahoe). Mantenha o `itlwm.kext` em `Enabled = false`. **Nunca ligue os dois.**
4. Adicione o boot-arg `itlwm_he=1` (liga o Wi-Fi 6).
5. Faça backup da pasta EFI e do `config.plist` antes, e reinicie.
**Como desfazer:** restaure o backup do `config.plist` (ou ponha `AirportItlwm.kext` em `Enabled = false` e tire o `itlwm_he=1`).
**Resultado:** 802.11ax, 5 GHz, 160 MHz, taxa do link ~490 Mbps, download ~420 Mbps, upload ~180 Mbps, ping ~2,5 ms, país BR. Observação: o `networksetup -getairportnetwork` diz "not associated" mesmo conectado (defeito de leitura deste driver). A ordem de rede fica Ethernet primeiro, Wi-Fi depois.
**Regras:** nunca carregue o `itlwm.kext` junto com o AirportItlwm/ForbiddenItlwm. Desligue o `IntelBTPatcher` ao usar o BTLEAdvFixup (o Lilu dá panic com dois plugins no mesmo ponto). Antes de atualizar o macOS, inicie uma vez sem `-btleadv`/BTLEAdvFixup. O `laobamac/itlwm` foi arquivado depois; o ForbiddenItlwm é o fork ativo.

**Bluetooth (AX200):** funciona com os kexts de Bluetooth da Intel que vêm no EFI do 1401 (`IntelBluetoothFirmware`, `BlueToolFixup`, `IntelBTPatcher`). O áudio funciona.

**Handoff e Continuidade (com iPhone):**
- **Funcionam:** Handoff e Continuidade. Precisam do **Bluetooth do iPhone LIGADO**. Com ele desligado a Continuidade parecia quebrada; ligar resolveu.
- **NÃO funcionam:** AirDrop (o AirportItlwm não implementa o AWDL; o ForbiddenItlwm diz ter, e não adotamos), Instant Hotspot, Câmera de Continuidade e o **Espelhamento do iPhone** (veja 22.8).

## 2. Chrome travando: ligar a aceleração de hardware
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

## 3. Abrir apps mais rápido (dylib do Vulkan sem 2.964 "binds" inúteis)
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

## 4. Sem protetor de tela (evita travar a tela de bloqueio)
**Sintoma:** depois de ficar inativo, a tela de bloqueio pisca e não deixa digitar; só reiniciando.
**Causa:** o protetor de tela dispara aos 20 min (padrão) e abre a tela de bloqueio, que desenha a foto do
usuário com o VFX. O driver recusa um formato de dados desse kernel, o VFX divide por zero e o
`SecurityAgent`/`loginwindow` caem (issues #569 #624 #705 do NullMoth, sem correção publicada).
**Contorno:**
```bash
defaults -currentHost write com.apple.screensaver idleTime -int 0
defaults write com.apple.screensaver askForPassword -int 0
defaults write com.apple.screensaver askForPasswordDelay -int 0
sudo pmset -a sleep 0 displaysleep 0 disksleep 0 powernap 0 standby 0 autopoweroff 0
```
**Como desfazer:**
```bash
defaults -currentHost delete com.apple.screensaver idleTime
sudo pmset -a sleep 10 displaysleep 10 disksleep 10 powernap 1 standby 1 autopoweroff 1
```
(Não bloqueie a tela manualmente nem com canto ativo "Bloquear Tela": causa o mesmo travamento.)

## 5. Cache de importação de superfícies (menos CPU ao trocar de mesa)
**Sintoma:** trocar de mesa/Mission Control ainda usa CPU para criar texturas a cada quadro.
**Causa:** o WindowServer importa a mesma superfície várias vezes. A chave `NVMTL_SURF_IMPORT_CACHE`
(desligada por padrão, o autor pede que se meça a captura de tela antes) guarda as importações.
**Correção** (reiniciar depois; faça o item 21 antes para existir o bloco "my settings"):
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
**Sintoma:** no Spotlight (⌘ Espaço) as linhas de aplicativos aparecem sem ícone.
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

## 7. Avisos gerais
- Chave `NVMTL_*` no `nvrm610.conf` só vale depois de reiniciar (o WindowServer lê no começo). Chave só de app
  pode ser testada abrindo o app com `NVMTL_PROCESS_ENV=1 NVMTL_CHAVE=valor /caminho/do/app`.
- Itens testados e **não** recomendados: `NVRM_EVENT_WAIT` para o Chrome (sem ganho medido), VRR do driver
  (sem benefício).
- Script de medição: `scripts/gestos.py` (CPU do WindowServer em Mission Control, Spotlight, Launchpad, F11 e troca de mesa).
- Para registrar um problema ao NullMoth, use "Send logs" no app 1401 e cole o ID na issue. Não publique serial,
  endereço MAC, IP, e-mail nem chaves.


## 8. Tela de bloqueio piscando/travando (SIGFPE no loginwindow, VFX/AvatarKit)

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


## 9. Troca de mesa (Space) congelando o mouse por ~100-300 ms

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


## 10. Gravacao de tela com OBS deixando o sistema lento
**Causa:** o OBS usa o codificador x264 (CPU). **Correcao:** OBS > Ajustes > Saida > Modo Avancado > Gravacao > Codificador "Dynamically Registered avc1 Video Encoder" (NVENC H.264 do driver). CPU do OBS ~110% -> ~66%. **Desfazer:** voltar para x264 / Modo Simples. Dica: a captura de tela inteira ja custa ~35% do WindowServer; feche o OBS ao assistir videos.

## 11. Quick Look (barra de espaco) em video pesado, mouse com lag
**Causa:** o Texto ao Vivo analisa cada quadro do video (processo `mediaanalysisd`), na CPU, porque o Hackintosh nao tem Neural Engine (~70% de CPU, pico 100%). **Correcao:** Ajustes > Geral > Idioma e Regiao > desligar "Texto ao Vivo". **Desfazer:** ligar de novo.

## 12. Chrome: paginas WebGL pesadas
Se o Chrome mostrar "Context Lost" e a pagina ficar em branco: confira se a aceleracao de hardware esta ligada (Chrome > Configuracoes > Sistema). Alguns sites (ex.: igloo.inc) derrubam a GPU por um erro do driver (`channel FAULTED ... FAULT_PDE addr 0x0` no kernel `fixIndexBuffer` do ANGLE); nenhum botao do nvrm610.conf resolve, so correcao no driver. NAO use `NVMTL_NO_BINDLESS=1`: o proprio Chrome para de desenhar.

## 13. Boot travando em `NVRM-xnu: bar1: placing BAR1` (O MAIOR PROBLEMA; resolvido bloqueando o NVMe do Windows no macOS)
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

## 14. DOCP/XMP na BIOS (RAM de 2400 para 3200 MHz)
**Sintoma:** RAM rodando abaixo do que o kit suporta. **Correcao:** BIOS > ligar DOCP (perfil 3200). **Resultado medido (4 pentes, Ryzen 5 3600):** leitura 1 thread 12,3 -> 25,7 GB/s; total ~25 -> ~39 GB/s. Sem panic e sem travar no BAR1. **Desfazer:** desligar o DOCP ou "Load Optimized Defaults" (depois confira de novo Above 4G, Resizable BAR, CSM desligado). Se a BIOS nao der video: Clear CMOS. Antes do DOCP, um panic de ~4 s no logd tinha sido atribuido a memoria com overclock; nao reapareceu.

## 15. Parar o `mediaanalysisd` (analise de fotos martelando o disco e a CPU)
**Sintoma:** SSD "lento", ~6000 transferencias/s com o app Fotos aberto. **Correcao:** `launchctl disable gui/$(id -u)/com.apple.mediaanalysisd` e depois `launchctl bootout gui/$(id -u)/com.apple.mediaanalysisd` (ou sair e entrar na conta). **Desfazer:** `launchctl enable gui/$(id -u)/com.apple.mediaanalysisd`. **Efeito:** sem a analise automatica de fotos/video (Texto ao Vivo em imagens, buscas por conteudo no Fotos).

## 16. OBS: desligar a previa
**Sintoma:** OBS parado gastava ~50% do WindowServer. **Correcao:** com o OBS fechado, em `~/Library/Application Support/obs-studio/user.ini` colocar `PreviewEnabled=false` (faca copia antes). **Resultado:** WindowServer ~50% -> ~31%. **Desfazer:** voltar para `true`.

## 17. Tempo do menu do OpenCore (5 -> 10 s)
`Misc > Boot > Timeout = 10`, para dar tempo de escolher a opcao. **Desfazer:** voltar para 5 (ou o backup do `config.plist`).

## 18. TRIM no SSD SATA (APLICADO e conferido: TRIM Support = Yes)
O macOS mostra "TRIM Support: No" em SSDs que nao reconhece. `sudo trimforce enable` liga o TRIM e **reinicia o Mac sozinho**. Ganho: o SSD mantem a velocidade de escrita com o tempo. Risco pequeno: firmware ruim de SSD barato pode dar problema; confira relatos do seu modelo antes. **Desfazer:** `sudo trimforce disable`.

## 19. Testado e DESCARTADO (para nao perder tempo)
- **VRR/FreeSync** (`nvfbvrr=1`): desfeito, nao ajuda.
- **Upload assincrono de superficie** (`NVMTL_ASYNC_SURFACE_UPLOAD=1`) e **boost da GPU em `hold`** (`NVRM_610_BOOST=hold`): sem ganho comprovado no WindowServer (o teste inicial estava errado; nao concluido). Nao mantidos.
- **`NVRM_EVENT_WAIT=1`** no Chrome: sem ganho claro; a variacao entre medicoes (2,5% a 15% de quadros lentos) e maior que a diferenca entre variantes.
- **Flags do Chrome** (`--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy`): pioraram.
- **Remover argumentos AMFI** e **trocar o Wi-Fi para `itlwm`**: nao fazer (AirportItlwm funciona).
- **Metodo de teste correto da troca de mesa pelo topo:** abrir o Mission Control e CLICAR nas miniaturas das mesas no topo (nao arrastar de lado, nem alternar ctrl+seta), contando os quadros por segundo do WindowServer (`debug.nvaccel_iop_flips`).

## 20. Chrome em sites WebGL pesados (ex.: landonorris.com)
**Sintoma:** o site engasga ao rolar, principalmente logo depois de carregar. No Windows, com o mesmo PC, ele fica fluido. Medido com um contador de quadros e rolagem real com a roda do mouse: de 2,5% a 15% dos quadros ficam acima de 20 ms (mediana 7 ms; a variação entre medições é grande).
**O que foi encontrado (perfil do processo de GPU do Chrome):**
- A thread de execução do driver (`nvmtl.execution`) fica ~79% ocupada esperando a GPU terminar cada envio (espera ativa na fence, `vk_common_WaitForFences`).
- A thread principal do processo de GPU fica ~52% ocupada copiando texturas escritas pela CPU em IOSurfaces (`setFragmentTexture` -> `nvmtlSurfaceIn`).
- O processo de GPU inteiro usa ~160% de CPU nesse site.
**O que PIOROU (não faça):** forçar rasterização por GPU e zero-copy com `--enable-gpu-rasterization --ignore-gpu-blocklist --enable-zero-copy` aumentou para 53-72 quadros acima de 20 ms e causou uma trava de 687 ms. A aceleração de hardware já estava ligada, então o custo de CPU é o envio de texturas do driver, e não uma opção do Chrome.
**O que não ajudou:** `NVRM_EVENT_WAIT=1` e as outras chaves do `nvrm610.conf` testadas (item 19). `NVMTL_NO_BINDLESS=1` quebra o Chrome (item 12).
**Conclusão:** o gargalo está no driver (espera pela GPU e cópia de texturas pela CPU), e não numa configuração. Dica: feche as abas WebGL que não usa.

## 21. Mission Control, trocar de mesa e janelas com CPU alta (WindowServer)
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

## 22. Problemas conhecidos: o que testamos, o que tentamos e o que continua sem solução
Estes problemas **não estão resolvidos**. Cada um mostra o que foi medido e o que foi tentado, para você não repetir. Ideias e resultados são bem-vindos.

**22.1 O igloo.inc perde o contexto WebGL (bug do driver).** Cerca de 2 s depois de carregar, a GPU dá falha (`channel FAULTED`, `MMU fault addr 0x0 type FAULT_PDE`), o processo de GPU reinicia e o Chrome bloqueia o WebGL da página ("caused context loss and was blocked"). Reproduzido 5 de 5 vezes num perfil limpo do Chrome.
- Encontrado: o dispatch que falha é o kernel de compute `fixIndexBuffer` do ANGLE (os dois anteriores terminam); um slot usado pelo shader não está ligado, então o endereço é 0. O uso de GPU e VRAM estava baixo, então não é carga nem memória.
- Tentado, todos ainda falham: `NVMTL_FC_SPEC`, `ASYNC_COMMIT=0`, `NO_BUFREUSE=1`, `GSUB_HOSTPTR_LIFT=0`, `RES2_WS=0`, `ZERO_FILL=0`, `GSUB_INFLIGHT=1`, `ARGBUF_SAMPLERS=1`. O `NVMTL_NO_BINDLESS=1` mostra "0 faults" só porque o Chrome morre antes (`vkCreateGraphicsPipelines` falha). O ANGLE sobre Vulkan não é permitido no Chrome do Mac. O lldb e o dtrace não pegaram a chamada que falha.
- Situação: precisa de correção no driver (o slot de descritor sem ligação no `fixIndexBuffer`). Nenhuma issue do NullMoth cita igloo ou `fixIndexBuffer`.

**22.2 O Chrome engasga em sites WebGL pesados (landonorris.com).** Veja o item 20. O driver espera a fence da GPU e copia texturas escritas pela CPU. Tentado e sem ganho: `NVRM_EVENT_WAIT=1`; forçar rasterização por GPU/zero-copy piorou. Não tentado: mudar o caminho de envio de texturas do driver.

**22.3 Trocar de mesa pelo topo do Mission Control melhorou, mas não chega a 144 fps.** Medi cerca de 65-75 quadros/s com poucos apps abertos (meta 144), com soluços de 20-40 ms. Um perfil de 13 s mostrou ~60% do tempo no CoreAnimation da Apple, na CPU (uma thread do Ryzen 3600), e ~40% no driver.
- Tentado: o sysctl (item 9, grande melhora na troca pelo Dock), host pages share (item 21), cache de importação (item 5), DOCP 3200 MHz (sem efeito nisso, e sem prejuízo). "Reduzir movimento" melhorou a mediana mas causou uma trava de 928 ms, e foi desfeito.
- Não resolvido: o custo que sobra é principalmente código da Apple na CPU, mais o envio síncrono do driver para as superfícies do WindowServer.

**22.4 Não está totalmente provado por que o travamento no BAR1 parou.** Bloquear o NVMe resolveu (item 13), mas não isolamos qual das três mudanças (bloqueio do NVMe, Global C-state desligado, ajuste de ociosidade da fonte) foi, nem se a causa real é o Fast Startup do Windows, o firmware do SSD ou o NVMeFix.

**22.5 Testes inconclusivos.** `NVMTL_ASYNC_SURFACE_UPLOAD=1` e `NVRM_610_BOOST=hold` no WindowServer. O primeiro teste de troca de mesa estava errado (não clicava nas mesas da barra do topo), então a conclusão foi retirada. O método válido está no item 19. Para refazer, é preciso um reboot por variante.

**22.6 O NVMe do Windows fica invisível no macOS.** É o preço da correção do item 13. Enquanto o bloqueio estiver ligado, não dá para ler arquivos do Windows pelo macOS.

**22.7 Hackintosh não tem Neural Engine.** Recursos que o usam caem para a CPU: a análise do Texto ao Vivo (`mediaanalysisd`) e o Quick Look em vídeo. Desligamos os dois (itens 11 e 15). Não há correção de GPU/driver para isso.

**22.8 O Espelhamento do iPhone não funciona.** O app pede a senha do Mac e depois mostra "Não é possível conectar ao iPhone". O Handoff e a Continuidade funcionam (item 1), então a ligação com o iPhone, o Bluetooth e o Wi-Fi estão bons.
- Tentado: conferir o Bluetooth ligado no iPhone (resolveu a Continuidade, não o Espelhamento); comparar o AirportItlwm com o ForbiddenItlwm (nenhum relato do Espelhamento funcionando em nenhum dos dois, e há uma issue aberta do ForbiddenItlwm sobre Screen Mirroring).
- Causa provável (não provada): o recurso pode exigir hardware Apple ou suporte do Secure Enclave que o Hackintosh não tem. Não achamos relato de Hackintosh em que funcione.
- Situação: sem solução.

## Licença
Este guia e os scripts de `scripts/` usam a licença [CC BY 4.0](LICENSE). Você pode copiar e adaptar, desde que dê o crédito. O driver do NullMoth **não** faz parte deste repositório e mantém a licença dele.
