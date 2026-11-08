// Session.qml
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick


Singleton {
  id: root

  // Solo nomi di comandi, nessuna logica: si sostituiscono senza toccare la UI.
  // Il lock passa da logind: hypridle lo riceve e avvia qs-lock.service, un solo ingresso.
  readonly property var lockCmd:     ["loginctl", "lock-session"]
  readonly property var sleepCmd:    ["systemctl", "suspend"]
  readonly property var rebootCmd:   ["systemctl", "reboot"]
  readonly property var shutdownCmd: ["systemctl", "poweroff"]

  // Voce che systemd-boot crea da solo quando trova Windows nella ESP.
  readonly property string windowsEntry: "auto-windows"
  // boot-windows-next (sudo senza password, system/) scrive Windows come voce salvata di systemd-boot:
  // resta selezionato anche ai riavvii di Windows Update. Se lo script non è installato, ripiego
  // sulla voce one-shot, che vale per un solo avvio.
  // Menu per 1 s invece dei 3 di loader.conf; non 0: per systemctl zero vuol dire menu senza timeout.
  readonly property var windowsCmd: ["sh", "-c",
    "sudo -n /usr/local/bin/boot-windows-next && exec systemctl reboot --boot-loader-menu=1"
    + " || exec systemctl reboot --boot-loader-entry=" + windowsEntry + " --boot-loader-menu=1"]

  // Vero solo se systemd-boot ha visto Windows a questo avvio: senza, il pulsante non compare.
  property bool hasWindows: false

  // Fire-and-forget: il processo sopravvive alla shell. Process servirebbe
  // solo se dovessimo leggerne l'output o l'exit code.
  function run(cmd) { Quickshell.execDetached(cmd) }

  function lock()     { root.run(root.lockCmd) }
  function sleep()    { root.run(root.sleepCmd) }
  function reboot()   { root.run(root.rebootCmd) }
  function shutdown() { root.run(root.shutdownCmd) }
  function rebootToWindows() { root.run(root.windowsCmd) }

  // Le voci del menu le pubblica logind (variabile EFI LoaderEntries): niente root,
  // a differenza di bootctl list che deve leggere /boot. Cambiano solo al riavvio.
  Process {
    running: true
    command: ["busctl", "--json=short", "get-property", "org.freedesktop.login1",
              "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "BootLoaderEntries"]

    stdout: StdioCollector {
      onStreamFinished: {
        try {
          root.hasWindows = JSON.parse(text).data.includes(root.windowsEntry)
        } catch (e) {
          console.warn("Session: voci di avvio illeggibili:", e)
        }
      }
    }
  }
}
