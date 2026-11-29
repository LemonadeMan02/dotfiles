// Time.qml
pragma Singleton

import Quickshell
import QtQuick


Singleton {
  id: root

  // Locale delle date in tutta la shell: nomi in inglese come il resto dell'interfaccia,
  // ma settimana che parte di lunedi' e giorno prima del mese. Esplicita e non quella di
  // sistema (en_US): cambiare LC_TIME toccherebbe ogni programma e vuole locale-gen.
  readonly property var locale: Qt.locale("en_GB")

  // Senza secondi: meno rumore visivo nella barra.
  readonly property string time: Qt.formatDateTime(clock.date, "hh:mm")
  readonly property string date: clock.date.toLocaleDateString(root.locale, "dddd, d MMM")

  SystemClock {
    id: clock
    // Un risveglio al minuto invece che al secondo.
    precision: SystemClock.Minutes
  }
}
