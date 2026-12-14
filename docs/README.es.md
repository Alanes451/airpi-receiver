# AirPi Receiver

**Convierte una Raspberry Pi y cualquier altavoz con entrada AUX en un receptor fiable de AirPlay 2, Spotify Connect y Bluetooth.**

[English](../README.md) · [Slovenčina](../README.sk.md) · [中文](README.zh.md) · **Español** · [Deutsch](README.de.md) · [☕ Invítame a un café](https://buymeacoffee.com/alanes)

Conecta tu equipo de música antiguo, unos altavoces activos o una barra de sonido al conector de 3,5 mm de la Pi,
enchúfala y en un minuto aparece en todos los teléfonos de casa. Sin apps en el teléfono y sin cuentas que configurar.
Está pensado para funcionar 24/7 durante años y se repara solo.

> Esta página es una guía rápida. La documentación completa (en inglés) está en [README.md](../README.md).

## Funciones

- **AirPlay 2** (multiroom con HomePod y otros), **Spotify Connect** (requiere Premium), **Bluetooth** (sin PIN)
- Instala solo lo que necesitas; suena una sola fuente a la vez
- Página web (`http://<dirección-de-la-pi>/`): qué suena, volumen, estado, ajustes, en 5 idiomas
- Guardián de autorreparación, vigilante de Wi-Fi, notificaciones opcionales al móvil (ntfy)
- Asistente de IA opcional (Claude Code o Codex) con tu propia cuenta

## Necesitas

- Raspberry Pi **3B / 3B+ / 4B** (con conector de 3,5 mm; la Pi 5 y la Zero no lo tienen), tarjeta SD de 8 GB o más
- **Fuente de alimentación oficial** (los cargadores débiles provocan cortes de Wi-Fi y de audio) y un altavoz con entrada AUX

## Instalación

1. Graba **Raspberry Pi OS Lite (64-bit)** con [Raspberry Pi Imager](https://www.raspberrypi.com/software/).
   En la personalización pon un nombre de host (p. ej. `airpi`), usuario y contraseña, el Wi-Fi y **activa SSH (con contraseña)**.
2. Instala AirPi Receiver (un asistente paso a paso te guía, también en español):
   - **Mac**: abre Terminal, pega esta línea y pulsa Enter:
     ```bash
     /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
     ```
   - **Windows**: descarga y haz doble clic en [`Install-AirPi-Windows.bat`](../Install-AirPi-Windows.bat) (si aparece SmartScreen: «Más información → Ejecutar de todas formas»).
   - **Linux / directamente en la Pi**:
     ```bash
     ssh tu-usuario@airpi.local
     curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh && sudo bash airpi-install.sh
     ```
3. Tras unos 10 minutos (20–45 con AirPlay 2) ya puedes usarlo: AirPlay (Centro de control), Spotify (Dispositivos), Bluetooth (Ajustes → Bluetooth).

## Aviso legal

AirPi Receiver es software libre que se ofrece «tal cual», sin garantía de ningún tipo ([licencia MIT](../LICENSE)). Los autores no
se hacen responsables de daños, pérdida de datos ni otros problemas. Usa una tarjeta SD sin datos importantes; el uso es bajo tu propio riesgo.

## Apoyo

Si ha devuelto la música a tus altavoces antiguos: ⭐ dale una estrella al repositorio o ☕ [invítame a un café](https://buymeacoffee.com/alanes). ¡Gracias!
