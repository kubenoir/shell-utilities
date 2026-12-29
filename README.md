# shell-utilities

Kisebb, egymástól független shell-segédeszközök gyűjteménye: VPN-segédszkript, Linux virtuális gép Androidon és színes bash-prompt.

## Tartalom

| Mappa | Mire való? |
|---|---|
| [csd-wrapper](csd-wrapper/) | Segédszkript az OpenConnecthez olyan Cisco AnyConnect VPN-ekhez, amelyek CSD (hostscan) ellenőrzést kérnek |
| [linux-on-android](linux-on-android/) | Alpine Linux telepítése QEMU virtuális gépbe Androidon, a Termux alkalmazásban, benne igény szerint Dockerrel |
| [powershell-for-bash](powershell-for-bash/) | Powerline stílusú bash-prompt, külön változatban a saját és a root felhasználónak; a neve ellenére nem kell hozzá PowerShell |

## Használat

| Mappa | Mi kell hozzá? | Lépések |
|---|---|---|
| `csd-wrapper` | Linux, bash, OpenConnect, `curl`, `gunzip` | [README](csd-wrapper/README.md) |
| `linux-on-android` | 64 bites Android, Termux, internetkapcsolat; a virtuális gép alapesetben 1 GB memóriát és legfeljebb 8 GB tárhelyet használ | [README](linux-on-android/README.md) |
| `powershell-for-bash` | bash, Git a `__git_ps1` függvénnyel, Powerline-jeleket tartalmazó betűkészlet | [README](powershell-for-bash/README.md) |

A prompt az időt, a gép nevét, az aktuális mappát, a futó háttérfolyamatok számát, a Git-ág állapotát és a hibás parancs kilépési kódját mutatja.

## Korlátok és biztonság

- **csd-wrapper:** a szkript a VPN-szerverről letöltött programot (`cstub`) futtat a gépeden, és a letöltött fájlokat nem ellenőrzi újra az ellenőrzőösszegük alapján. Csak megbízható szerverhez használd, lehetőleg korlátozott jogú felhasználóval (`--csd-user`).
- **linux-on-android:** a telefonon a QEMU szoftveresen emulálja az x86_64-es processzort, ezért a virtuális gép lassú.
- **linux-on-android:** az SSH-port csak a `127.0.0.1` címen érhető el, és SSH-n a `root` csak kulccsal léphet be. A telepítő az üres `root` jelszót is elfogadja, ezért adj meg erős jelszót. A kulcson nincs jelszó, ezért a virtuális gép mappáját ne tedd megosztott tárhelyre.
- **powershell-for-bash:** a színek és az elrendezés a fájlokba vannak írva, külön beállítás nincs. A Linux szöveges konzolján (`TERM=linux`) a prompt nem kapcsol be.

A repóban nincs CI, a szkripteket semmi sem ellenőrzi automatikusan.

## Licenc

A repó [MIT-licencű](LICENSE), a következő kivétellel:

- **csd-wrapper:** a [wrapper.sh](csd-wrapper/wrapper.sh) az OpenConnect 8.20-as verziójában található [csd-wrapper.sh](https://gitlab.com/openconnect/openconnect/-/blob/v8.20/trojans/csd-wrapper.sh) módosított változata, a licence [LGPL 2.1](csd-wrapper/LICENSE).
