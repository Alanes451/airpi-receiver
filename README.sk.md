# AirPi Receiver

**Z Raspberry Pi a akéhokoľvek reproduktora s AUX vstupom spraví spoľahlivý prijímač AirPlay 2, Spotify Connect a Bluetooth.**

[![Licencia: MIT](https://img.shields.io/badge/licencia-MIT-blue)](LICENSE)
![Raspberry Pi 3 / 4](https://img.shields.io/badge/Raspberry%20Pi-3%20%7C%204-c51a4a)
![AirPlay 2 · Spotify Connect · Bluetooth](https://img.shields.io/badge/AirPlay%202%20·%20Spotify%20·%20Bluetooth-black)
[![Kúp mi kávu](https://img.shields.io/badge/☕-Kúp%20mi%20kávu-ffdd00)](https://buymeacoffee.com/alanes)

[English](README.md) · **Slovenčina** · [中文](docs/README.zh.md) · [Español](docs/README.es.md) · [Deutsch](docs/README.de.md)

Starú vežu, aktívne reproduktory alebo soundbar zapojíš do 3,5 mm jacku na Pi a Pi do zásuvky.
Asi o minútu ho vidia všetky telefóny v domácnosti. Do telefónu netreba žiadnu appku a nič sa nenastavuje.
Je navrhnutý tak, aby roky bežal 24/7 bez zásahu.

**Inštalácia = tri otázky**: adresa Pi, meno a heslo. Zvyšok spraví sprievodca v tvojom jazyku
(English, 中文, Español, Deutsch, Slovenčina).

---

## Čo vie

- **AirPlay 2** s multiroomom: zoskupíš ho s HomePodom, Apple TV a inými AirPlay 2 reproduktormi ([shairport-sync](https://github.com/mikebrady/shairport-sync) + [nqptp](https://github.com/mikebrady/nqptp))
- **Spotify Connect**: v appke Spotify sa objaví v *Zariadeniach* ([raspotify](https://github.com/dtcooper/raspotify) / librespot, 320 kbps). Potrebuje Spotify Premium.
- **Bluetooth reproduktor** (A2DP): párovanie bez PINu, známe telefóny sa pripájajú samy ([bluez-alsa](https://github.com/arkq/bluez-alsa))
- **Hrá len jeden zdroj**: keď pustíš niečo nové, predchádzajúci zdroj sa zastaví, ako pri komerčných streamovacích reproduktoroch
- **Múdry Bluetooth**: telefón, ktorý sa po príchode domov pripojí sám a nič nehrá, sa po 30 s odpojí, aby zvuky notifikácií nešli do reproduktorov. Pripojený telefón posiela digitálne ticho a vstavaný merač ho rozlíši od skutočnej hudby.
- **Hlasitosť z webu**: celková hlasitosť aj hlasitosť toho, kto práve hrá. Pohne aj posuvníkom v telefóne (Bluetooth AVRCP, AirPlay diaľkové ovládanie).
- **Webová stránka** (`http://<pi>/`): čo hrá, hlasitosť, zdroje, Wi-Fi, napájanie, teplota, test zvuku, nastavenia. V 5 jazykoch.
- **Len to, čo chceš**: nemáš Spotify? Netreba Bluetooth? V inštalátore to jednoducho nevyberieš.
- **Voliteľný AI pomocník**: na Pi nainštaluje [Claude Code](https://www.anthropic.com/claude-code) alebo [Codex](https://openai.com/codex/); pozná toto zariadenie a vie ho bežnou rečou skontrolovať a opraviť (tvoj vlastný účet, s projektom sa nič nezdieľa).
- **Samooprava 24/7**: strážca každých 30 s skontroluje každú funkciu a postupne ju opraví (podrobnosti nižšie)
- **Hlásenia do mobilu** (voliteľné, [ntfy](https://ntfy.sh)): spustenie, obnova Wi-Fi, podpätie, pád služby
- **Šetrí SD kartu**: logy majú limit; prežije výpadok prúdu

## Čo potrebuješ

| | |
|---|---|
| Raspberry Pi | **Pi 3B / 3B+ / 4B** (potrebuje 3,5 mm audio jack; Pi 5 ani Zero ho nemajú) |
| SD karta | 8 GB a viac |
| Zdroj | **oficiálny zdroj Raspberry Pi** (Pi 3: 5,1 V / 2,5 A micro-USB, Pi 4: 5,1 V / 3 A USB-C). Slabé nabíjačky od mobilov spôsobujú výpadky Wi-Fi aj zvuku! |
| Reproduktor | čokoľvek s AUX / linkovým vstupom + kábel s 3,5 mm jackom |
| Sieť | Wi-Fi alebo ethernet, v rovnakej sieti ako telefóny |

## Inštalácia

### 1. Priprav SD kartu

1. Do počítača si stiahni [Raspberry Pi Imager](https://www.raspberrypi.com/software/).
2. Vyber model Pi a **Raspberry Pi OS Lite (64-bit)**. Je v časti *Raspberry Pi OS (other)*.
3. Keď sa Imager spýta *„Would you like to apply OS customisation settings?“*, klikni **Edit settings** a nastav:
   - **hostname**, napr. `airpi`
   - **meno a heslo** používateľa. Zapamätaj si ich, budú treba v kroku 2.
   - **Wi-Fi** (názov a heslo) a krajinu
   - na karte *Services*: **Enable SSH → Use password authentication**
4. Zapíš kartu, vlož ju do Pi a zapni ho. Prvý štart trvá 2–3 minúty.
5. IP adresu Pi nájdeš v zozname zariadení v routeri. Môžeš použiť aj `airpi.local` (hostname + `.local`).

### 2. Nainštaluj AirPi Receiver

Vyber si spôsob. Všetky sa pýtajú to isté v sprievodcovi krok za krokom (jazyk, súhlas s upozornením, názov
reproduktora, čo nainštalovať, voliteľné doplnky) a potom si Pi všetko stiahne a pripraví samo:
**asi 10 minút, s AirPlay 2 20–45 minút** (kompiluje sa priamo na Pi).
Do počítača sa nič neinštaluje a môžeš ho aj zavrieť – inštalácia na Pi pokračuje.

#### 🍎 Mac – najjednoduchšie

1. Otvor **Terminál** (`⌘ medzerník`, napíš *Terminal*, Enter).
2. Vlož tento riadok a stlač **Enter**:

   ```bash
   /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/Install-AirPi.command)"
   ```

3. Odpovedaj na okná, ktoré vyskočia. Na konci je adresa webovej stránky skopírovaná do schránky a jedným
   klikom ju otvoríš.

<details>
<summary>Radšej dvojklik na súbor?</summary>

1. Na tejto stránke klikni **Code → Download ZIP** a ZIP otvor, aby sa rozbalil.
2. Dvakrát klikni na **`Install-AirPi.command`**.
3. macOS hlási, že sa *nedá otvoriť* / *Apple nemohol overiť…*? To sa stane s každým skriptom z internetu,
   ktorý nie je podpísaný plateným účtom Apple vývojára:
   1. Klikni **Hotovo** (nie *Presunúť do koša*).
   2. Otvor **Nastavenia systému → Súkromie a bezpečnosť**, zroluj dole a pri *„Install-AirPi.command“ bol zablokovaný*
      klikni **Aj tak otvoriť** a potvrď heslom Macu.
   3. Znova dvakrát klikni na súbor a vyber **Otvoriť**.

   Alebo bez zmeny nastavení: otvor **Terminál**, napíš `bash ` (s medzerou), pretiahni súbor do okna a stlač **Enter**.
</details>

#### 🪟 Windows 10 / 11

1. Stiahni [`Install-AirPi-Windows.bat`](Install-AirPi-Windows.bat) (*Download raw file*) a dvakrát naň klikni.
   Ak Windows hlási *„Systém Windows ochránil váš počítač“*, klikni **Ďalšie informácie → Spustiť aj tak**.
2. Zadaj adresu Pi a meno a keď sa spýta, napíš heslo k Pi (píšeš ho priamo do SSH, skript ho nevidí).
   Sprievodca pokračuje v tom istom okne.

#### 🐧 Linux alebo priamo na Pi

```bash
ssh tvoje-meno@airpi.local
curl -fsSL https://raw.githubusercontent.com/Alanes451/airpi-receiver/main/install.sh -o airpi-install.sh
sudo bash airpi-install.sh
```

Alebo naklonuj a nainštaluj: `git clone https://github.com/Alanes451/airpi-receiver.git && cd airpi-receiver && sudo ./install.sh`

<details>
<summary>Voľby inštalátora (na automatizáciu)</summary>

```
--lang en|zh|es|de|sk        jazyk sprievodcu, webu a hlásení
--name "Kuchyňa"             názov v AirPlay, Spotify a Bluetooth
--components ZOZNAM          airplay,spotify,bluetooth (predvolene všetko)
--ai none|claude|codex       voliteľný AI pomocník ("claude,codex" = oba)
--user MENO                  komu sa nainštaluje AI pomocník (predvolene ten, kto spustil sudo)
--hostname MENO              zmení aj hostname Pi
--yes                        bez sprievodcu (súhlasíš s upozornením nižšie); na konci reštart
--no-reboot, --detach, --force
```
Opakované spustenie je bezpečné: aktualizuje na novú verziu a nastavenia ponechá.
Takto môžeš neskôr aj pridať alebo odobrať súčasť.
</details>

### 3. Hraj

| Zdroj | Ako |
|---|---|
| **AirPlay** | iPhone/iPad/Mac: Ovládacie centrum → ikona AirPlay → *AirPi*. Na zoskupenie s inými AirPlay 2 reproduktormi zaškrtni viac zariadení. |
| **Spotify** | Spotify → ikona *Zariadenia* → *AirPi* (Spotify Premium) |
| **Bluetooth** | Telefón → Nastavenia → Bluetooth → *AirPi*. Bez PINu; potom sa telefón pripája sám. |
| **Web** | `http://<IP-adresa>/` alebo `http://airpi.local/`. Tip: na iPhone *Zdieľať → Pridať na plochu*. |

## Webová stránka

- **Teraz hrá**: skladba, interpret, zdroj a kto hrá. Pri Bluetooth aj prehrať/pauza/ďalšia.
- **Hlasitosť výstupu**: celková úroveň na jacku, v nastaveniach sa dá obmedziť. **Hlasitosť zdroja** mení hlasitosť telefónu alebo AirPlay odosielateľa, ktorý práve hrá. Keď sa pripojí hosť cez Bluetooth, zosilníš ho alebo stíšiš odtiaľto.
- **🔊 Test zvuku**: povie „Front left / Front right“, takže overíš zapojenie.
- **Zdroje**: stav AirPlay / Spotify / Bluetooth, spárované telefóny a prepínač na skrytie pred novými Bluetooth zariadeniami.
- **Systém**: Wi-Fi a signál, napájanie (história podpätia, napätia, frekvencia CPU, obmedzenia), teplota, RAM, doba behu, stav strážcu a jeho posledný zásah.
- **Nastavenia**: názov, jazyk, limit hlasitosti, arbiter zdrojov, časy odpájania Bluetooth, AirPlay loudness a rozsah hlasitosti, kvalita a normalizácia Spotify, hlásenia do mobilu.
- **Údržba**: reštart audia, reštart Pi.

## Navrhnuté na 24/7

| Problém | Čo sa stane automaticky |
|---|---|
| Služba spadne | systemd ju hneď reštartuje, vždy (bez limitu pokusov) |
| Služba je zlyhaná/zastavená | **strážca** ju do minúty spustí |
| Zaseknutý zvukový prúd | reštart služby, ktorá ho drží |
| AirPlay nepočúva / nie je vidieť v sieti | reštart nqptp + shairport-sync → avahi → celé audio → (20 min) reštart Pi |
| Bluetooth adaptér vypnutý / neodpovedá | zapnutie → reštart bluetooth + bluealsa → reload ovládača → (20 min) reštart Pi |
| Výpadok Wi-Fi | znovupripojenie (1 min) → reload ovládača Wi-Fi (3 min) → reštart Pi (10 min) |
| Web neodpovedá | reštart |
| Nesynchronizovaný čas, plný disk, málo RAM, prehriatie | oprava alebo hlásenie |
| Zamrznutie systému | hardvérový watchdog reštartuje Pi; kernel panic → reštart po 10 s |
| Výpadok prúdu | všetko nabehne samo; logy ostanú, aby sa dala zistiť príčina |

Pi sa reštartuje len pri pretrvávajúcom kritickom probléme, nikdy v prvých 15 minútach po štarte a najviac raz za 6 hodín.
Úspora energie Wi-Fi je vypnutá (Wi-Fi čip na Pi s ňou vypadáva). Audio služby majú vysokú prioritu a sú chránené
pred OOM killerom.

Údržba: `sudo touch /run/airpi/guard-pause`. Strážca potom hodinu len pozoruje.

## Hlásenia do mobilu (voliteľné)

1. Nainštaluj si bezplatnú appku **ntfy** ([iOS](https://apps.apple.com/app/ntfy/id1625396347), [Android](https://play.google.com/store/apps/details?id=io.heckel.ntfy)).
2. Na webe otvor **Nastavenia → Hlásenia do mobilu**, zapni ich a **ulož**.
3. V appke ntfy klikni **+**, zadaj **tému** z webu a stlač **Poslať test**.

Téma je náhodná a funguje ako heslo. Kto ju pozná, vidí hlásenia, preto ju nikomu nedávaj.
Môžeš použiť aj vlastný ntfy server.

## AI pomocník (voliteľný)

Ak si v inštalátore vybral AI pomocníka, pripoj sa na Pi a napíš `airpi-ai`:

```bash
ssh tvoje-meno@airpi.local
airpi-ai
```

Prvýkrát ukáže odkaz – otvor ho v mobile alebo počítači a prihlás sa **svojím** účtom Claude (Anthropic) alebo
ChatGPT (OpenAI). Potom sa pýtaj normálne, v akomkoľvek jazyku: *„Prečo včera v noci prestala hrať hudba?“*,
*„Je môj zdroj v poriadku?“*. Pomocník má návod k tomuto zariadeniu (`~/airpi-assistant/CLAUDE.md`), pred
zásahom do siete alebo reštartom sa vždy spýta a zmeny zapisuje do `~/airpi-assistant/NOTES.md`. Bez hesla smie
spustiť len pár AirPi príkazov (kontrola, použitie nastavení, reštart audio služieb); na všetko ostatné treba tvoje heslo.

- Doinštalovať neskôr: `sudo airpi-install-ai claude` (alebo `codex`). Odstrániť pracovný priečinok: `sudo airpi-install-ai remove`.
- Prihlásenie do Codexu bez prehliadača používa *device code login* – ak nejde, zapni ho v ChatGPT → Settings → Security.
- Používanie sa platí z tvojho vlastného AI predplatného. Projekt AirPi Receiver tvoj účet ani dáta nevidí.

## Užitočné príkazy (na Pi)

```bash
airpi-ai                                   # AI pomocník (ak je nainštalovaný)
sudo airpi-health                          # kontrola všetkého, návratový kód 0 = všetko OK
journalctl -u airpi-guard -b               # čo strážca robil od štartu
journalctl -u airpi-arbiter -u airpi-bt-idle -b
sudo airpi-uninstall                       # odinštalovanie (s --purge odstráni všetko)
```

## Riešenie problémov

- **Vypadáva Wi-Fi alebo zvuk, web hlási „Podpätie“**: zdroj alebo kábel je slabý. Je to najčastejší problém
  s Raspberry Pi. Použi oficiálny zdroj.
- **Bluetooth praská**: Wi-Fi a Bluetooth zdieľajú na Pi jeden rádiový čip. Pripoj Pi na **5 GHz Wi-Fi** alebo
  ethernet a telefón maj do pár metrov.
- **AirPlay/Spotify zariadenie nevidno**: telefón a Pi musia byť v rovnakej sieti a router musí medzi zariadeniami
  púšťať multicast/mDNS. Na hosťovskej sieti vypni „client isolation“ / „AP isolation“.
- **Spotify zariadenie neukazuje**: Spotify Connect cez librespot vyžaduje účet Spotify Premium.
- **Nedá sa zoskupiť s mojím AirPlay reproduktorom**: zoskupiť sa dajú len zariadenia s AirPlay **2**, staršie AirPlay 1 nie.

## Ako to funguje

```
iPhone/Mac ──AirPlay 2──► shairport-sync ──────────────► hw:Headphones ─┐
Spotify ─────Connect────► librespot (raspotify) ───────► jack (plug)  ──┼──► 3,5 mm jack ──► reproduktor
Telefón ──Bluetooth A2DP► bluealsa ► bluealsa-aplay ► merač zvuku ► softvol „Bluetooth“ ─┘
                                                     (karta bcm2835 mixuje 8 hardvérových prúdov sama)
airpi-arbiter: hrá len jeden zdroj │ airpi-bt-idle: odpája tiché telefóny │ airpi-bt-volume: hlasitosť telefón ⇄ web
airpi-guard + airpi-wifi-watchdog: samooprava │ airpi-web: webová stránka (port 80, neprivilegovaný používateľ)
```

Celý kód AirPi Receivera tvoria malé Python/Bash skripty a systemd jednotky, plus drobný merač v C, v [`rootfs/`](rootfs) a [`src/`](src).
Nastavenia sú v `/var/lib/airpi/settings.json`. Root pomocník `airpi-apply` ich overí a vygeneruje konfiguráciu
všetkých služieb.

## Bezpečnosť

- **Heslo zostáva u teba.** Mac inštalátor ho drží len v pamäti počas behu a posiela ho iba cez šifrované SSH
  spojenie (nikdy nie v príkazovom riadku, v logu ani nikomu inému). Pri Windows a Linuxe ho píšeš priamo do SSH/sudo.
  Nikam sa nič neposiela okrem bežného sťahovania z GitHubu, Debianu a repozitára raspotify.
- Žiadne účty: Spotify Connect ani AirPlay nepotrebujú prihlásenie na Pi, takže na ňom nie sú uložené žiadne prihlasovacie údaje.
- Webová stránka **nemá heslo** a je určená len pre domácu sieť. Port 80 nesprístupňuj do internetu.
  Otváraj ju cez IP adresu alebo `http://<názov>.local/` – iné mená odmietne (ochrana proti DNS rebinding)
  a prijíma príkazy len zo svojej vlastnej stránky (ochrana proti CSRF).
- Kým je zariadenie viditeľné cez Bluetooth, ktokoľvek v dosahu môže spárovať telefón a pustiť zvuk, ako pri každom
  Bluetooth reproduktore. Keď máš telefóny spárované, na webe vypni *Viditeľný pre nové BT zariadenia*.
  Cez Bluetooth sa prijíma len zvuk – klávesnice, myši a Bluetooth sieť sú vypnuté.

## Upozornenie

AirPi Receiver je bezplatný open-source softvér poskytovaný **„tak, ako je“, bez akejkoľvek záruky** (pozri [MIT licenciu](LICENSE)).
Autori ani prispievatelia **nezodpovedajú za žiadne škody, stratu údajov ani iné problémy** spôsobené jeho používaním.
Inštalátor mení systémové nastavenia Raspberry Pi – použi nanovo nahratú SD kartu bez dôležitých údajov.
Používaš ho na vlastné riziko.

## Poďakovanie a licencie

AirPi Receiver je pod [licenciou MIT](LICENSE). Stavia na výborných open-source projektoch, ktoré inštalátor sťahuje
z ich oficiálnych zdrojov. V tomto repozitári nie sú:
[shairport-sync](https://github.com/mikebrady/shairport-sync) a [nqptp](https://github.com/mikebrady/nqptp) (Mike Brady),
[raspotify](https://github.com/dtcooper/raspotify) / [librespot](https://github.com/librespot-org/librespot),
[bluez-alsa](https://github.com/arkq/bluez-alsa), BlueZ, ALSA, Avahi a Raspberry Pi OS. Každý má vlastnú licenciu.

AirPlay je ochranná známka Apple Inc., Spotify je ochranná známka Spotify AB, Bluetooth je ochranná známka Bluetooth SIG,
Raspberry Pi je ochranná známka Raspberry Pi Ltd. Projekt s nimi nie je nijako spojený.

## Podpora

AirPi Receiver je zadarmo a vznikol vo voľnom čase. Ak vrátil hudbu do tvojich starých reproduktorov:

- ⭐ **daj repozitáru hviezdičku** – pomôže to ďalším ľuďom ho nájsť,
- ☕ **kúp mi kávu** – projekt tak môže pokračovať:

[![Kúp mi kávu](https://img.shields.io/badge/K%C3%BAp%20mi%20k%C3%A1vu-☕-ffdd00?style=for-the-badge)](https://buymeacoffee.com/alanes)

Hlásenia chýb, preklady a pull requesty sú vítané – pozri [CONTRIBUTING.md](CONTRIBUTING.md).
