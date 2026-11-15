# dotfiles

Config del desktop Hyprland, gestite con [GNU Stow](https://www.gnu.org/software/stow/).

## 1. Cosa copre

Da un'Arch Linux appena installata allo stato attuale:

- sessione **Hyprland** avviata da **uwsm**, con autologin su tty1 e un lock Quickshell come schermata di login;
- **Quickshell** come barra, launcher, notifiche e dashboard;
- colori generati da **matugen** a partire dallo sfondo (**awww**), condivisi da Quickshell, Hyprland, kitty e Dolphin;
- terminale **kitty** con **fish** e **starship** (la login shell resta bash);
- GPU **Nvidia** con il driver `nvidia-open`;
- rete con **systemd-networkd** e **systemd-resolved** (niente NetworkManager);
- audio con **PipeWire**, più Bluetooth e stampa.

Pacchetti Stow nel repo: `autostart bash dolphin fish hypr khal kitty matugen quickshell scripts starship systemd uwsm vdirsyncer`. `system/` non è un pacchetto Stow: i suoi file si copiano in `/etc` (sezione 6).

Non copre l'installazione di Arch: partizioni, bootloader, kernel, microcode e firmware si scelgono durante l'installazione e dipendono dalla macchina.

### Prerequisiti

- Arch Linux installata con il kernel `linux`: `nvidia-open` funziona solo con quello (vedi sezione 4).
- Un utente normale con `sudo`.
- Rete già funzionante: la configurazione di systemd-networkd (`/etc/systemd/network/`) non è nel repo.
- Il repository `[multilib]` abilitato prima di installare i pacchetti: serve a Steam e a `lib32-nvidia-utils` (vedi sezione 3).

## 2. Clonare il repo

Il repo sta in `~/dotfiles`, ed è il percorso usato dai comandi di questo README. Non è un obbligo: `.stowrc` nella radice del repo dice a Stow di collegare in `~` (`--target=~`), quindi funziona da qualunque cartella. Senza, Stow collegherebbe nella cartella superiore a quella del repo.

`git` serve prima della lista pacchetti, che sta nel repo:

```fish
sudo pacman -S --needed git
git clone https://github.com/LemonadeMan02/dotfiles.git ~/dotfiles
cd ~/dotfiles
```

Il clone via HTTPS non richiede chiavi SSH. Per fare push, una volta configurata la chiave:

```fish
git remote set-url origin git@github.com:LemonadeMan02/dotfiles.git
```

### Installazione rapida

[`install.sh`](install.sh) fa in ordine i passi delle sezioni 3-7: abilita `[multilib]`, installa i pacchetti delle due liste e yay, collega i pacchetti Stow (mettendo da parte i `.bash_profile` e `.bashrc` di `/etc/skel`), copia i file di `system/`, toglie lo splash e rigenera la UKI (solo se `hooks.conf` o il preset sono cambiati), abilita i servizi di sistema e utente. Va lanciato come utente normale; pacman e yay chiedono conferma come sempre.

```fish
./install.sh
systemctl reboot
```

Si può rilanciare: salta quello che è già fatto. Si ferma prima di toccare `~` se Stow trova conflitti, e all'inizio se `autologin.conf` nomina un altro utente (sezione 10). Sfondi, calendario e chiave SSH restano a mano (sezioni 8-9). Le sezioni seguenti spiegano cosa fa ogni passo e servono per farli a mano.

## 3. Pacchetti

### Abilitare `[multilib]`

Va fatto **prima** dell'installazione: senza, `lib32-nvidia-utils` e `steam` non si trovano e fallisce l'intera transazione.

In `/etc/pacman.conf` togli il `#` davanti alle due righe della sezione `[multilib]`:

```fish
sudoedit /etc/pacman.conf
```

Controlla il risultato:

```fish
grep -A1 '^\[multilib\]' /etc/pacman.conf
```

Le due righe devono uscire senza `#` davanti:

```
[multilib]
Include = /etc/pacman.d/mirrorlist
```

Poi aggiorna i database e il sistema:

```fish
sudo pacman -Syu
```

### Repo ufficiali

[`pkglist.txt`](pkglist.txt) ha un pacchetto per riga, divisi in gruppi. `sed` toglie commenti e righe vuote, e `-` fa leggere a pacman l'elenco da stdin (`man pacman`):

```fish
sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' pkglist.txt | sudo pacman -S --needed -
```

`--needed` salta quelli già installati, quindi il comando si può rilanciare.

### Helper AUR (yay)

yay non è nei repo ufficiali: la prima volta si compila a mano con `makepkg` (servono `git` e `base-devel`, già installati al passo prima):

```fish
git clone https://aur.archlinux.org/yay.git /tmp/yay
cd /tmp/yay && makepkg -si
cd ~/dotfiles
```

Se in `/etc/makepkg.conf` è attiva l'opzione `debug`, `makepkg -si` installa anche `yay-debug`: non serve, si può rimuovere con `sudo pacman -Rns yay-debug`.

### AUR

[`pkglist-aur.txt`](pkglist-aur.txt), stesso formato:

```fish
sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' pkglist-aur.txt | yay -S --needed -
```

Oggi la lista contiene solo yay, quindi il comando non installa niente: serve per i pacchetti AUR che si aggiungeranno.

## 4. Nvidia

I pacchetti sono nel gruppo Nvidia di `pkglist.txt`:

- `nvidia-open`: modulo per il kernel `linux`. Con altri kernel (`linux-lts`, `linux-zen`, …) serve invece `nvidia-open-dkms` più gli header del kernel (`linux-lts-headers`, …);
- `libva-nvidia-driver`: decodifica video in hardware (VA-API);
- `egl-wayland`: arriva già con `nvidia-utils`, è in lista perché la wiki di Hyprland lo richiede;
- `lib32-nvidia-utils`: driver a 32 bit per Steam.

Nessun parametro del kernel e nessun file in `/etc/modprobe.d`: con i driver attuali il DRM kernel mode setting che serve a Wayland è già attivo di default.

Le variabili d'ambiente per Nvidia (`LIBVA_DRIVER_NAME`, `__GLX_VENDOR_LIBRARY_NAME`, `CUDA_DISABLE_PERF_BOOST`) sono in `uwsm/.config/uwsm/env` e arrivano con Stow (sezione 5), commentate lì.

Dopo l'installazione riavvia, così si carica il modulo al posto di `nouveau`, poi controlla:

```fish
cat /sys/module/nvidia_drm/parameters/modeset   # Y
vainfo                                          # dalla sessione grafica: "Driver version" cita NVDEC
```

Riferimenti: [Arch Wiki — NVIDIA](https://wiki.archlinux.org/title/NVIDIA), [wiki.hypr.land — Nvidia](https://wiki.hypr.land/Nvidia/).

## 5. Collegare con Stow

Ogni cartella del repo è un pacchetto Stow: `stow <pacchetto>` crea in `~` i symlink verso i suoi file. I comandi vanno lanciati dalla radice del repo: è lì che Stow legge `.stowrc`.

Prima crea `~/.config`: se manca, Stow collegherebbe l'intera cartella al primo pacchetto invece di crearla.

```fish
mkdir -p ~/.config
cd ~/dotfiles
```

### Pacchetti normali

Qui Stow può collegare la cartella intera (per esempio `~/.config/hypr` → repo), perché ci scrivono solo queste config:

```fish
stow -n -v bash dolphin fish hypr khal kitty matugen quickshell starship uwsm vdirsyncer   # prova, non tocca niente
stow -v bash dolphin fish hypr khal kitty matugen quickshell starship uwsm vdirsyncer
```

Su un'installazione nuova `/etc/skel` ha già creato `~/.bash_profile` e `~/.bashrc`: spostali da parte prima di Stow (`mv ~/.bash_profile ~/.bash_profile.bak`, idem per `.bashrc`), altrimenti la prova segnala un conflitto.

fish scrive `fish_variables` dentro `~/.config/fish`, quindi nel repo: è in `.gitignore`. Anche `funcsave` e `fish_config` (quando salva il prompt) scrivono in `~/.config/fish/functions`, cioè nel repo: quei file compaiono in `git status` e vanno committati o cancellati.

### Pacchetti con `--no-folding`

`~/.config/systemd/user`, `~/.config/autostart` e `~/.local/bin` sono cartelle in cui scrivono anche altri (`systemctl --user enable` crea le cartelle `*.wants/`, altre app aggiungono `.desktop` o eseguibili). Con `--no-folding` Stow crea cartelle vere e collega solo i singoli file; senza, quei file finirebbero nel repo.

```fish
stow -n -v --no-folding systemd autostart scripts   # prova
stow -v --no-folding systemd autostart scripts
systemctl --user daemon-reload
```

`daemon-reload` fa leggere a systemd le unit appena collegate (`awww.service`, `quickshell.service`); si abilitano nella sezione 7.

Non usare `stow */`: collegherebbe anche eventuali cartelle che non sono pacchetti.

### Conflitti

Se un file esiste già in `~` (per esempio una config di default), la prova con `-n` lo segnala come conflitto (`existing target`) e Stow non collega niente di quel comando: il conflitto annulla l'intera invocazione, anche per gli altri pacchetti elencati. Sposta da parte la cartella intera (così Stow può collegarla come le altre) e ripeti:

```fish
mv ~/.config/kitty ~/.config/kitty.bak
```

Evita `--adopt` alla cieca: sposta il file locale dentro il repo al posto di quello versionato. Se lo usi, controlla subito con `git diff` e ripristina i file sovrascritti con `git restore <file>`.

Riferimenti: `man stow`, [Arch Wiki — Dotfiles](https://wiki.archlinux.org/title/Dotfiles).

## 6. Servizi di sistema

Quelli abilitati su questa macchina, oltre ai default di systemd.

Rete, DNS e ora (se l'installazione li ha già abilitati, il comando non cambia niente):

```fish
sudo systemctl enable --now systemd-networkd systemd-resolved systemd-timesyncd
```

`systemd-networkd` abilita da solo anche `systemd-networkd-wait-online` e i suoi socket.

Con systemd-resolved, `/etc/resolv.conf` deve puntare al suo stub resolver:

```fish
sudo ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
```

Bluetooth, stampa e TRIM settimanale degli SSD:

```fish
sudo systemctl enable --now bluetooth.service cups.socket cups.path cups.service fstrim.timer
```

### Login: autologin e lock Quickshell

Nessun display manager: getty fa l'autologin su tty1, `~/.bash_profile` (pacchetto `bash`) avvia `uwsm start hyprland.desktop`, e la prima cosa che parte nella sessione è il lock Quickshell (`qs-lock.service`, sezione 7). Un solo compositor dal boot al desktop, quindi nessun cambio di modalità dei monitor tra login e sessione.

La password del lock passa da PAM (`/etc/pam.d/qs-lock`), che sblocca anche gnome-keyring: le app trovano i loro segreti come dopo un login normale. Le app in `autostart.lua` passano da `after-unlock` (pacchetto `scripts`) e partono solo dopo il primo sblocco: avviate prima, troverebbero il portachiavi chiuso e aprirebbero una richiesta della sua password dietro il lock.

I file di sistema stanno in `system/`, con gli stessi percorsi che hanno sotto `/`. Non è un pacchetto Stow: si **copiano**, perché un file letto da root non deve essere un symlink verso la home, dove l'utente può modificarlo. Dopo ogni modifica sotto `system/` si ripete il relativo `install`.

```fish
sudo install -Dm644 system/etc/pam.d/qs-lock /etc/pam.d/qs-lock
sudo install -Dm644 system/etc/systemd/system/getty@tty1.service.d/autologin.conf /etc/systemd/system/getty@tty1.service.d/autologin.conf
sudo install -Dm644 system/etc/mkinitcpio.conf.d/hooks.conf /etc/mkinitcpio.conf.d/hooks.conf
sudo systemctl daemon-reload
```

`autologin.conf` contiene il nome utente: su un'altra macchina va cambiato prima dell'`install` (sezione 10).

In `.bash_profile`, `uwsm check may-start` avvia la sessione solo su tty1 e solo se non ce n'è già una grafica: gli altri TTY e SSH restano shell normali.

Se la sessione non parte: Ctrl+Alt+F3, login, e `uwsm start hyprland.desktop`. Log: `journalctl -b -u getty@tty1`, `journalctl --user -b -u qs-lock`.

Se il lock smette di rispondere: da un altro TTY, `systemctl --user restart qs-lock.service` riaggancia un lock nuovo alla sessione, che resta bloccata nel frattempo (serve `allow_session_lock_restore` in `hyprland.lua`, già attivo).

Se il lock non parte proprio (per esempio un aggiornamento di Quickshell rompe `lock.qml`): dopo 5 avvii falliti systemd si arrende e `OnFailure=` lancia `qs-lock-fallback.service` (script `qs-lock-fallback`, pacchetto `scripts`). Il ripiego è `hyprlock`; se manca o fallisce anche lui, una sessione ancora aperta viene chiusa con `uwsm stop`, perché con l'autologin il lock è l'unica password. Una sessione già bloccata resta bloccata. Con `hyprlock` il portachiavi non si sblocca e le app di `after-unlock` non partono: è un ripiego per non restare col desktop aperto, il lock va poi riparato (`journalctl --user -b -u qs-lock`).

### Avvio

Dal menu di systemd-boot si vedono le righe del kernel e di systemd (`[  OK  ] Started ...`), poi il lock. systemd-boot avvia una UKI (`/boot/EFI/Linux/arch-linux.efi`): kernel, initramfs e riga di comando stanno in un unico file generato da mkinitcpio, che systemd-boot trova da solo senza file in `/boot/loader/entries/`; la riga di comando è `/etc/kernel/cmdline` più gli eventuali file in `/etc/cmdline.d/`.

Le righe di avvio non rallentano il boot, quindi restano. Il resto è zitto:

| Cosa | Dove |
|---|---|
| initramfs con `systemd` invece di `udev` | `/etc/mkinitcpio.conf.d/hooks.conf` |
| niente logo Arch di `systemd-stub` | `default_options` senza `--splash` in `/etc/mkinitcpio.d/linux.preset` (non versionato) |
| niente `/etc/issue` né riga di autologin | opzioni di agetty in `autologin.conf` |
| niente "Last login" | `~/.hushlogin` (pacchetto `bash`) |
| niente messaggi di uwsm | stdout in `/dev/null` in `.bash_profile` |

Dopo aver copiato `hooks.conf`, si toglie lo splash e si rigenera la UKI:

```fish
sudo sed -i 's|^default_options=.*|default_options=""|' /etc/mkinitcpio.d/linux.preset
sudo mkinitcpio -P
```

Per tornare all'avvio silenzioso (https://wiki.archlinux.org/title/Silent_boot): `quiet loglevel=3 rd.udev.log_level=3 systemd.show_status=false` in `/etc/cmdline.d/silent.conf`, poi `sudo mkinitcpio -P`.

`seatd` su questa macchina risulta abilitato, ma non serve: la sessione passa da `systemd-logind`. Non si abilita.

### Dual boot con Windows

Windows serve solo per League of Legends: Vanguard non gira su Linux né in macchina virtuale, e può chiedere TPM 2.0, Secure Boot, Memory Integrity e IOMMU (https://support.riotgames.com/en-us/riot/performance/vanguard-security-requirements). Windows sta sull'NVMe, 150 GiB dopo la partizione di Arch, e usa la stessa ESP (`/boot`, 1 GiB): systemd-boot trova `EFI/Microsoft/Boot/bootmgfw.efi` e aggiunge da solo la voce `auto-windows`.

**1. Spazio.** btrfs si restringe da montato. Prima il filesystem con margine, poi la partizione, poi il filesystem torna a riempirla; PARTUUID e UUID non cambiano, quindi `fstab` e la riga di comando restano valide. p2 inizia a 1025 MiB, quindi la fine a 781 GiB lascia ~780 GiB ad Arch:

```fish
sudo btrfs filesystem resize 770G /
sudo parted /dev/nvme0n1 resizepart 2 781GiB
sudo btrfs filesystem resize max /
lsblk /dev/nvme0n1
```

**2. Menu.** In `/boot/loader/loader.conf` (non versionato) `timeout 3`: con `0` il menu compare solo tenendo premuto Spazio. Più `default @saved`: riparte l'ultimo sistema avviato, così i riavvii di Windows Update tornano in Windows invece di finire in Arch.

**3. Installazione.** Chiavetta con Ventoy (AUR `ventoy-bin`) e l'ISO di Windows 11: `install.wim` supera i 4 GiB, quindi una copia a mano su FAT32 non basta. Secure Boot ancora spento: all'installazione basta che la scheda lo supporti. Installazione personalizzata, solo lo **spazio non allocato** sul disco da ~930 GB, senza toccare la partizione EFI. Account locale.

**4. Windows, al primo avvio**, da terminale amministratore:

```
powercfg /h off
reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
```

Il primo spegne l'avvio rapido, che lascia l'NTFS ibernato e impedisce a Linux di montare in scrittura le partizioni di Windows. Il secondo fa leggere l'orologio in UTC come Arch. Poi va spenta la crittografia del dispositivo (Impostazioni → Privacy e sicurezza): accendere il Secure Boot cambia le misure del TPM e BitLocker chiederebbe la chiave di ripristino.

**5. Secure Boot con chiavi proprie** (https://wiki.archlinux.org/title/Unified_Extensible_Firmware_Interface/Secure_Boot#sbctl). Nel BIOS: Secure Boot → Key Management → cancellare le chiavi (Setup Mode), Secure Boot ancora spento. Poi:

```fish
sudo pacman -S sbctl
sbctl status                      # Setup Mode: Enabled
sudo sbctl create-keys
sudo sbctl enroll-keys -m
sudo sbctl sign -s -o /usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed /usr/lib/systemd/boot/efi/systemd-bootx64.efi
sudo bootctl install
sudo sbctl sign -s /boot/EFI/BOOT/BOOTX64.EFI
sudo sbctl sign -s /boot/EFI/Linux/arch-linux.efi
sudo sbctl sign -s /boot/EFI/Linux/arch-linux-fallback.efi
sudo sbctl verify
```

`-m` aggiunge le chiavi Microsoft: senza, non partono Windows e le option ROM (la scheda video, schermo nero già nel BIOS). Il `.signed` accanto all'originale è quello che `bootctl` installa e aggiorna, quindi systemd-boot resta firmato; la UKI la rifirma l'hook di sbctl a ogni `mkinitcpio`. `bootmgfw.efi` di Windows è già firmato da Microsoft.

Poi nel BIOS Secure Boot acceso, più IOMMU (AMD) o VT-d (Intel); in Windows Sicurezza dispositivi → Isolamento core → Integrità della memoria. Da Arch, `bootctl status` deve dire `Secure Boot: enabled (user)`. Se Arch non parte, spegnere il Secure Boot dal BIOS riporta tutto com'era.

**6. Ordine di avvio.** Windows si mette primo a ogni grosso aggiornamento: `efibootmgr` mostra l'ordine, `sudo efibootmgr -o 0003,...` rimette `Linux Boot Manager` in testa.

**Riavviare in Windows.** Nella Dashboard (SUPER+D) compare il pulsante Windows, tenendo premuto. Una voce one-shot (`systemctl reboot --boot-loader-entry=auto-windows`) non basta: systemd-boot non la salva in `LoaderEntryLastBooted`, quindi il primo riavvio di Windows Update tornerebbe in Arch. Il pulsante lancia invece `boot-windows-next` (`system/usr/local/bin/`), che scrive `auto-windows` come voce salvata, come se fosse stata scelta dal menu; poi `systemctl reboot --boot-loader-menu=1`, menu per un secondo. Windows resta il default finché nel menu non si sceglie Arch. Lo script gira come root senza password grazie a `system/etc/sudoers.d/boot-windows-next`, che lo permette solo senza argomenti; senza i due file il pulsante ripiega sulla voce one-shot. Si installano con `install.sh`, o a mano:

```fish
visudo -cf system/etc/sudoers.d/boot-windows-next
sudo install -Dm755 system/usr/local/bin/boot-windows-next /usr/local/bin/boot-windows-next
sudo install -Dm440 system/etc/sudoers.d/boot-windows-next /etc/sudoers.d/boot-windows-next
```

Quickshell lo mostra solo se logind elenca la voce `auto-windows` (proprietà `BootLoaderEntries`, `services/Session.qml`).

I due dischi dati sono ext4, una partizione ciascuno, con l'etichetta del device: `/mnt/WD` (SSD NVMe WD_BLACK SN850X da 2 TB, giochi) e `/mnt/SEAGATE` (HDD Seagate ST2000DM008 da 2 TB). Il btrfs di sistema sulla SSD principale ha l'etichetta `SD`. Sono in `/etc/fstab` (non versionato) per UUID, con `nofail`. Windows non li legge: non ci sono dischi condivisi tra i due sistemi.

Dopo un riavvio da Windows può capitare che le cuffie USB Logitech (046d:0aba, porta 1-9.3) restino bloccate: il kernel riprova per circa due minuti (`device descriptor read/64, error -110` in rosso) e poi le lascia perdere. Basta staccarle e riattaccarle. `snd_hda_intel ... no codecs found!` c'è a ogni avvio ed è innocuo: è l'audio integrato senza codec, l'uscita usata è la MSI USB Audio.

## 7. Servizi utente

Partono con la sessione grafica: uwsm avvia `graphical-session.target` e questi servizi sono legati a quel target (`WantedBy=` e `PartOf=graphical-session.target`), quindi si fermano e ripartono con la sessione.

| Servizio | Da dove | Cosa fa |
|---|---|---|
| `quickshell.service` | repo (`systemd/`) | barra, launcher, notifiche, dashboard, calendario, meteo |
| `awww.service` | repo (`systemd/`) | demone dello sfondo |
| `qs-lock.service` | repo (`systemd/`) | lock screen: parte con la sessione (fa da schermata di login) e a ogni blocco, termina allo sblocco; barra e sfondo aspettano che lo schermo sia coperto (`Before=`) |
| `qs-lock-fallback.service` | repo (`systemd/`) | lock di riserva: non si abilita, parte da `OnFailure=` di `qs-lock.service` (sezione 6) |
| `hypridle.service` | pacchetto `hypridle` | da inattivo: blocco con `qs-lock` a 5 min, monitor spenti a 5 min e mezzo (`hypridle.conf`) |
| `hyprpolkitagent.service` | pacchetto `hyprpolkitagent` | finestra per le richieste di password polkit |

Si abilitano dopo Stow (sezione 5), **senza** `--now`: fuori dalla sessione grafica non partirebbero (`Requisite=graphical-session.target`, e hypridle e hyprpolkitagent richiedono `WAYLAND_DISPLAY`).

```fish
systemctl --user enable qs-lock.service quickshell.service awww.service hypridle.service hyprpolkitagent.service
```

Per PipeWire, WirePlumber, gnome-keyring e xdg-user-dirs non servono comandi: i loro pacchetti li abilitano per tutti gli utenti.

Log di un servizio: `journalctl --user -u quickshell`.

## 8. Primo login

Riavvia:

```fish
systemctl reboot
```

Il PC arriva da solo al lock: dopo la password la sessione è già Hyprland tramite uwsm, che carica `~/.config/uwsm/env` e attiva `graphical-session.target`, e quindi i servizi della sezione 7.

Per controllare che la sessione sia quella giusta, da kitty:

```fish
systemctl --user is-active graphical-session.target   # active
```

Al primo avvio i colori sono quelli di ripiego: lo schema di matugen si genera nella sezione 9.

## 9. Stato fuori dal repo

Questi file non sono versionati: si creano da soli o al primo uso.

| File | Chi lo crea |
|---|---|
| `~/.local/state/quickshell/config.json` | Quickshell al primo avvio, con i default (tema scuro, colori dinamici, sfondi da `~/Wallpapers`) |
| `~/.local/state/quickshell/colors.json` | matugen, al primo sfondo scelto |
| `~/.local/state/hypr/colors.lua` | matugen, idem |
| `~/.local/state/kitty/colors.conf` | matugen, idem |
| `~/.local/state/qt6ct/colors.conf`, `~/.config/qt6ct/qt6ct.conf` | matugen, idem (tema Qt di Dolphin) |
| `~/.config/kdeglobals`, `~/.local/share/color-schemes/Matugen.colors` | matugen, idem (colori e icone di Dolphin) |
| `~/.local/share/user-places.xbel` | Dolphin al primo avvio; le cartelle utente le aggiunge `dolphin-places` (vedi sotto) |
| `~/.local/share/vdirsyncer/google-ical-url` | tu, a mano: vedi sotto |
| `~/.local/share/calendars/google/` | vdirsyncer, a ogni sincronizzazione |
| `~/.local/state/vdirsyncer/status/` | vdirsyncer, idem |

### Google Calendar

Il calendario arriva in sola lettura dall'indirizzo segreto iCal di Google: vdirsyncer lo scarica in `~/.local/share/calendars/google/`, khal lo legge, Quickshell interroga khal all'apertura del pannello dell'orologio.

L'indirizzo si trova in Google Calendar → Impostazioni → il calendario → Integra calendario → **Indirizzo segreto in formato iCal**. Chi lo possiede legge il calendario: sta fuori dal repo e vdirsyncer lo legge con `url.fetch` (`vdirsyncer/.config/vdirsyncer/config`).

```fish
mkdir -p ~/.local/share/vdirsyncer ~/.local/share/calendars/google ~/.local/state/vdirsyncer
read -s -P "URL iCal: " url; and printf '%s\n' $url > ~/.local/share/vdirsyncer/google-ical-url; and set -e url
chmod 600 ~/.local/share/vdirsyncer/google-ical-url
vdirsyncer discover google
vdirsyncer sync
khal list today 30d
```

Non metterlo in `~/.config/vdirsyncer`: quella cartella è un symlink al repo (sezione 5).

Poi il timer del pacchetto, ogni 15 minuti. Non dipende dalla sessione grafica, quindi qui si usa `--now`:

```fish
systemctl --user enable --now vdirsyncer.timer
```

Un indirizzo iCal esporta un solo calendario: per altri calendari servono altri storage `http` in `vdirsyncer/.config/vdirsyncer/config`.

### Sfondi e colori

Gli sfondi non sono nel repo. Crea la cartella e copiaci le immagini:

```fish
mkdir -p ~/Wallpapers
```

Poi da Quickshell: launcher (SUPER+Space) → **Wallpaper**, e scegli un'immagine. Quickshell lancia `matugen image <file> -m dark`, che imposta lo sfondo con awww e scrive i file dei colori; Hyprland e kitty si ricaricano da soli (`post_hook` in `matugen/.config/matugen/config.toml`). Ai login successivi awww ripristina l'ultimo sfondo.

Per usare un'altra cartella, cambia `wallpaperDir` in `config.json`.

### Dolphin

Tema scuro con i colori di matugen, icone Breeze con le cartelle nel colore primario, anteprime di video, PDF e immagini (pacchetti in `pkglist.txt`, gruppo App).

- **Tema**: Dolphin, fuori da Plasma, prende la palette da qt6ct e il resto dallo schema KDE, quindi servono entrambi; matugen li genera dallo stesso sfondo (`matugen/.config/matugen/templates/qt6ct*.conf` e `kde-colors`). `QT_QPA_PLATFORMTHEME=qt6ct` vale solo per Dolphin: lo imposta il wrapper `scripts/.local/bin/dolphin`, che nel PATH viene prima di `/usr/bin`, e per l'avvio via D-Bus il drop-in `systemd/.config/systemd/user/plasma-dolphin.service.d/qt6ct.conf`. In `uwsm/env` cambierebbe icone e font anche a Quickshell.
- **Apri con → Altra applicazione**: l'elenco delle app viene dal menu di `archlinux-xdg-menu`. uwsm imposta `XDG_MENU_PREFIX=hyprland-`, per cui non esiste nessun menu: wrapper e drop-in lo portano ad `arch-`.
- **Cambio di sfondo**: le finestre già aperte tengono i colori vecchi, quelle nuove prendono i nuovi. Se Dolphin è partito via D-Bus resta aperto in background: `systemctl --user restart plasma-dolphin`.
- **Impostazioni** (`dolphin/.config/dolphinrc`): barra di stato intera con zoom e spazio libero, anteprime al passaggio del mouse, icone a 80 px, schema `Matugen`. Il file è senza commenti perché Dolphin lo riscrive e li cancellerebbe; le chiavi sono in `/usr/share/config.kcfg/dolphin_*.kcfg`. Le modifiche fatte da Impostazioni finiscono nel repo tramite il symlink: controlla `git diff`.
- **Places**: le cartelle utente (Documenti, Download, Immagini, Musica, Video, Progetti) le aggiunge lo script `dolphin-places`. Il file dei Places lo crea Dolphin al primo avvio e contiene i dischi della macchina, quindi non sta nel repo. Apri Dolphin una volta, chiudilo e lancia:

```fish
dolphin-places
```

### Cartella Immagini

Lo script `screenshot` salva in `$(xdg-user-dir PICTURES)/Screenshots`. Le cartelle utente (`~/Pictures`, …) le crea `xdg-user-dirs.service` al login; per crearle subito:

```fish
xdg-user-dirs-update
```

## 10. Adattamenti per un'altra macchina

Queste config contengono valori legati a questo PC. Su un'altra macchina vanno cambiati a mano.

### Monitor — `hypr/.config/hypr/monitors.lua`

Due monitor identificati per descrizione (`desc:Dell Inc. AW3225QF`, `desc:LG Electronics LG ULTRAGEAR`), con risoluzione, posizione e scala. Descrizioni e modi disponibili:

```fish
hyprctl monitors all
```

Da `monitors.ordered` dipendono anche i workspace: 5 per monitor, 1-5 sul primo e 6-10 sul secondo. Con un numero diverso di monitor vanno adattati `monitors.ordered`, i set di tasti in `hypr/.config/hypr/workspaces.lua` (riga dei numeri per il primo, tastierino per il secondo) e, se cambia il numero di workspace per monitor, anche `perMonitor` in `quickshell/.config/quickshell/services/Workspaces.qml`. La panoramica si adatta da sola: le miniature si misurano sullo schermo su cui si apre.

### Interfaccia di rete

Niente da fare: `quickshell/.config/quickshell/services/Net.qml` usa l'interfaccia della route IPv4 di default (`/proc/net/route`).

### Meteo — `~/.local/state/quickshell/config.json`

Le coordinate passate a Open-Meteo stanno nella sezione `weather` di `config.json`, fuori dal repo. Senza quella sezione valgono i default di `services/Config.qml` (41.9, 12.5: Roma). Per cambiarle, a mano nel file:

```json
"weather": { "latitude": 45.46, "longitude": 9.19 }
```

Quickshell rilegge il file da solo e aggiorna il meteo.

### Tastiera — `hypr/.config/hypr/hyprland.lua`

`kb_layout = "gb"` con `kb_variant = "extd"`, che vale anche per la password del lock. Vale solo dentro Hyprland: la console usa il layout di sistema (`localectl`).

### Utente dell'autologin — `system/etc/systemd/system/getty@tty1.service.d/autologin.conf`

`--autologin lemonademan`: va il tuo utente, prima dell'`install` della sezione 6.

Lo stesso nome apre la riga di `system/etc/sudoers.d/boot-windows-next` (pulsante Windows, sezione 6): va cambiato anche lì. `install.sh` si ferma se uno dei due file non nomina l'utente che lo lancia.

## 11. Pacchetti sostituiti

Questi pacchetti c'erano in passato e non vanno reinstallati: il loro lavoro ora lo fa qualcos'altro, e alcuni entrerebbero in conflitto.

| Pacchetto | Sostituito da | Perché non reinstallarlo |
|---|---|---|
| `dunst` | Quickshell (`services/Notifications.qml`) | sul bus D-Bus un solo processo può essere il server delle notifiche (`org.freedesktop.Notifications`); con dunst installato i due se lo contenderebbero, per esempio mentre Quickshell si riavvia |
| `polkit-kde-agent` | `hyprpolkitagent` (servizio utente, sezione 7) | in una sessione si registra un solo agente polkit: due agenti si contendono le richieste di password |
| `sddm`, `greetd` | autologin su tty1 e lock Quickshell (sezione 6) | un display manager abilitato occupa tty1 al posto di getty: l'autologin non parte e si torna a due compositor con lo stacco fra login e sessione |
| `playerctl` | Quickshell (`services/Media.qml`) | i tasti multimediali sono `GlobalShortcut` di Quickshell che comandano il player via MPRIS; nessun processo esterno a ogni pressione |
| `wofi` | launcher di Quickshell (SUPER+Space) | nessuna config lo usa più: sarebbe solo un secondo launcher |

Se uno di questi arriva come dipendenza di un altro pacchetto, controlla che non parta. dunst in particolare non ha bisogno di essere avviato: si attiva da solo via D-Bus alla prima notifica, se in quel momento nessun altro è il server.

## 12. Verifica finale

Tutti comandi in sola lettura, da `~/dotfiles` e dalla sessione Hyprland.

Pacchetti: `pacman -T` stampa i pacchetti della lista che **non** sono installati, quindi nessun output = tutto a posto.

```fish
sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' pkglist.txt | pacman -T -
sed -e 's/#.*//' -e 's/[[:space:]]//g' -e '/^$/d' pkglist-aur.txt | pacman -T -
```

Servizi di sistema (sezione 6), tutti `enabled`:

```fish
systemctl is-enabled getty@tty1 systemd-networkd systemd-resolved systemd-timesyncd bluetooth cups.socket cups.path cups.service fstrim.timer
```

Servizi utente (sezione 7), tutti `active`, tranne `qs-lock` che è `enabled` ma si chiude allo sblocco:

```fish
systemctl --user is-active quickshell awww hypridle hyprpolkitagent
systemctl --user is-enabled qs-lock
```

Calendario (sezione 9): il timer `active`, khal che risponde con gli eventi:

```fish
systemctl --user is-active vdirsyncer.timer
khal list today 7d
```

Symlink di Stow: il primo comando elenca quelli verso il repo, il secondo quelli verso il repo ma rotti (nessun output = nessuno rotto):

```fish
find ~/.config ~/.local/bin -maxdepth 4 -type l -lname '*dotfiles*' -printf '%p -> %l\n'
find ~/.config ~/.local/bin -maxdepth 4 -xtype l -lname '*dotfiles*'
```

Dolphin passa dal wrapper (`~/.local/bin/dolphin`) e il drop-in D-Bus è attivo (`Environment=QT_QPA_PLATFORMTHEME=qt6ct XDG_MENU_PREFIX=arch-`):

```fish
command -s dolphin
systemctl --user show -p Environment plasma-dolphin
```

Config di Hyprland, nessun errore:

```fish
hyprctl configerrors
```

Confronto completo fra liste e sistema, in sola lettura: pacchetti in lista ma non installati, espliciti assenti dalle liste, pacchetti AUR nella lista ufficiale e viceversa. Esce con 1 se trova differenze:

```fish
./check-packages.sh
```

## 13. Fonti

- [Arch Wiki — pacman](https://wiki.archlinux.org/title/Pacman) e [pacman/Tips and tricks](https://wiki.archlinux.org/title/Pacman/Tips_and_tricks) (liste di pacchetti), `man pacman`
- [Arch Wiki — Arch User Repository](https://wiki.archlinux.org/title/Arch_User_Repository) (`makepkg`)
- [Arch Wiki — Dotfiles](https://wiki.archlinux.org/title/Dotfiles), [manuale di GNU Stow](https://www.gnu.org/software/stow/manual/), `man stow`
- [Arch Wiki — systemd/User](https://wiki.archlinux.org/title/Systemd/User)
- [Arch Wiki — Universal Wayland Session Manager](https://wiki.archlinux.org/title/Universal_Wayland_Session_Manager)
- [Arch Wiki — Getty](https://wiki.archlinux.org/title/Getty) (autologin), [Quickshell — WlSessionLock](https://quickshell.org/docs/types/Quickshell.Wayland/WlSessionLock/), [Quickshell — PamContext](https://quickshell.org/docs/types/Quickshell.Services.Pam/PamContext/)
- [Arch Wiki — NVIDIA](https://wiki.archlinux.org/title/NVIDIA)
- [Arch Wiki — systemd-networkd](https://wiki.archlinux.org/title/Systemd-networkd) e [systemd-resolved](https://wiki.archlinux.org/title/Systemd-resolved)
- [wiki.hypr.land](https://wiki.hypr.land/), in particolare [Nvidia](https://wiki.hypr.land/Nvidia/)
- [Documentazione di Quickshell](https://quickshell.org/docs)
