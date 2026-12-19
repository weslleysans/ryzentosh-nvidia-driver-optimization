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

## O que tem aqui
[`docs/GUIDE-pt-BR.md`](docs/GUIDE-pt-BR.md) (português) e [`docs/GUIDE.md`](docs/GUIDE.md) (inglês). Cada item tem: sintoma, causa, correção, **como desfazer** e resultado medido.

Destaques:
- **Boot travando em `NVRM-xnu: bar1: placing BAR1`**: corrigido bloqueando o `IONVMeFamily`, para o macOS não mexer no NVMe do Windows.
- Travadas ao trocar de mesa (WindowServer esperando o lock do acelerador): corrigido com um sysctl.
- Queda da tela de bloqueio (SIGFPE no loginwindow) e ícones do Spotlight corrigidos.
- Abrir apps mais rápido, gravação no OBS com NVENC, DOCP 3200 MHz, TRIM em SSD SATA genérico.
- Uma lista do que foi testado e **não ajudou**.

## Segurança
- Faça um item por vez e teste antes do próximo.
- Guarde um backup da pasta EFI e do `config.plist`. Nunca formate nem mexa no disco do Windows.
- São resultados de uma pessoa em uma máquina. O seu hardware pode se comportar diferente. Use por sua conta e risco.
