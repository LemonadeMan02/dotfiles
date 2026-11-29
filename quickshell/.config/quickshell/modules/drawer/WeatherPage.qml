// WeatherPage.qml
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../services"


// Pagina del meteo: orologio al centro dell'orbita delle ore, a destra il giorno scelto.
RowLayout {
  id: root
  spacing: Theme.spacingL

  // Giorno mostrato: 0 = oggi. Il cassetto nasce a ogni apertura, quindi riparte da oggi.
  property int day: 0

  readonly property bool today: root.day === 0
  readonly property var info: Weather.daily[root.day] ?? null

  SystemClock {
    id: clock
    precision: SystemClock.Seconds
  }

  // Un orologio a parte per l'orbita: il suo modello cambia una volta l'ora, non ogni secondo.
  SystemClock {
    id: hourClock
    precision: SystemClock.Hours
  }

  function step(n) {
    root.day = Math.max(0, Math.min(Weather.daily.length - 1, root.day + n))
    Drawers.poke()
  }

  // ── Orbita delle ore e orologio ─────────────────────────────────────
  // Stesso schema di Today: entrambi riempiono, lo spazio si divide 2 : 1.
  // Pesi 200 e 100, non 2 e 1: la colonna ha una larghezza minima (le spaziature delle sue
  // righe) e un peso piu' piccolo di quella verrebbe alzato, sbilanciando il rapporto.
  HourOrbit {
    Layout.fillWidth: true
    Layout.preferredWidth: 200
    hours: Weather.hoursFor(root.day, hourClock.hours)
    highlightFirst: root.today

    ColumnLayout {
      spacing: 0

      RowLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 0

        Text {
          Layout.alignment: Qt.AlignBaseline
          text: Qt.formatDateTime(clock.date, "hh:mm")
          color: Theme.foreground
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontDisplay
          font.weight: Theme.weightBold
        }

        Text {
          Layout.alignment: Qt.AlignBaseline
          text: Qt.formatDateTime(clock.date, ":ss")
          color: Theme.accent
          font.family: Theme.fontFamily
          font.pixelSize: Theme.fontXl
          font.weight: Theme.weightBold
        }
      }

      Text {
        Layout.alignment: Qt.AlignHCenter
        text: clock.date.toLocaleDateString(Time.locale, "dddd, d MMMM")
        color: Theme.foregroundDim
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontM
        font.weight: Theme.weightNormal
      }
    }
  }

  // ── Giorno scelto ───────────────────────────────────────────────────
  ColumnLayout {
    Layout.fillWidth: true
    Layout.preferredWidth: 100
    Layout.fillHeight: true
    Layout.topMargin: Theme.spacingL
    Layout.bottomMargin: Theme.spacingL
    Layout.rightMargin: Theme.spacingL
    spacing: Theme.spacingS

    // Striscia dei giorni: tutta la settimana a colpo d'occhio, un click sceglie il giorno.
    RowLayout {
      Layout.fillWidth: true
      spacing: Theme.spacingXs

      Repeater {
        model: Weather.daily

        delegate: Rectangle {
          id: dayChip
          required property var modelData
          required property int index

          readonly property bool chosen: dayChip.index === root.day

          // Tutti riempiono con lo stesso peso: sette chip larghi uguali, qualunque sia il testo.
          Layout.fillWidth: true
          Layout.preferredWidth: 1
          implicitHeight: dayColumn.implicitHeight + Theme.spacingM * 2
          radius: Theme.radiusS
          antialiasing: true
          color: dayChip.chosen     ? Theme.surfaceInverse
               : dayHover.hovered   ? Theme.surfaceHover
                                    : Theme.surfaceSolid

          Behavior on color {
            ColorAnimation { duration: Theme.durFast }
          }

          ColumnLayout {
            id: dayColumn
            anchors.centerIn: parent
            spacing: Theme.spacingXs

            // Due lettere come nel calendario: sette chip devono stare in un terzo del pannello.
            Text {
              Layout.alignment: Qt.AlignHCenter
              text: Time.locale.dayName(dayChip.modelData.date.getDay(), Locale.ShortFormat).slice(0, 2)
              color: dayChip.chosen ? Theme.onInverse : Theme.foregroundDim
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontXs
              font.weight: Theme.weightBold
              font.capitalization: Font.AllUppercase
            }

            // Oggi l'icona di adesso (anche notturna), gli altri giorni quella del giorno.
            Text {
              Layout.alignment: Qt.AlignHCenter
              text: dayChip.index === 0 ? Weather.icon : dayChip.modelData.icon
              color: dayChip.chosen ? Theme.onInverse : Theme.foreground
              font.family: Theme.nerdFontFamily
              font.pixelSize: Theme.iconXs
            }

            Text {
              Layout.alignment: Qt.AlignHCenter
              text: Math.round(dayChip.modelData.max) + "°"
              color: dayChip.chosen ? Theme.onInverse : Theme.foreground
              font.family: Theme.fontFamily
              font.pixelSize: Theme.fontXs
              font.weight: Theme.weightBold
            }
          }

          HoverHandler {
            id: dayHover
            cursorShape: Qt.PointingHandCursor
          }

          TapHandler {
            onTapped: root.step(dayChip.index - root.day)
          }
        }
      }

      // Rotella: giu' = giorno dopo, come scorrere in avanti nel tempo.
      WheelHandler {
        onWheel: (event) => root.step(event.angleDelta.y > 0 ? -1 : 1)
      }
    }

    // Condizione e temperatura: oggi quelle attuali, gli altri giorni icona e massima del giorno.
    RowLayout {
      Layout.alignment: Qt.AlignRight
      Layout.topMargin: Theme.spacingM
      spacing: Theme.spacingL

      Text {
        Layout.alignment: Qt.AlignVCenter
        visible: Weather.ready
        text: root.today ? Weather.icon : (root.info?.icon ?? "")
        color: Theme.foregroundDim
        font.family: Theme.nerdFontFamily
        font.pixelSize: Theme.iconXl
      }

      // Gradi interi: il decimale non lo percepisce nessuno e allargava il numero.
      Text {
        Layout.alignment: Qt.AlignVCenter
        text: !Weather.ready ? "--"
            : Math.round(root.today ? Weather.temperature : (root.info?.max ?? 0)) + "°"
        color: Theme.foreground
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontDisplay
        font.weight: Theme.weightBold
      }
    }

    // Giorno e condizione su una riga: il nome del giorno prima stava fra le frecce.
    Text {
      Layout.alignment: Qt.AlignRight
      text: (root.today ? "Today"
             : root.info ? Time.locale.dayName(root.info.date.getDay(), Locale.LongFormat) : "")
            + "  ·  " + (root.today ? Weather.description : (root.info?.description ?? ""))
      color: Theme.foregroundDim
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontM
      font.weight: Theme.weightNormal
    }

    Text {
      Layout.alignment: Qt.AlignRight
      visible: root.info !== null
      text: "Min " + Math.round(root.info?.min ?? 0) + "°  ·  Max " + Math.round(root.info?.max ?? 0) + "°"
      color: Theme.muted
      font.family: Theme.fontFamily
      font.pixelSize: Theme.fontS
    }

    Item { Layout.fillHeight: true }

    // Oggi i valori attuali, gli altri giorni quelli del giorno. Pioggia sempre come probabilita' del giorno.
    RowLayout {
      Layout.alignment: Qt.AlignRight
      spacing: Theme.spacingL

      // Scala del vento: 60 km/h riempie l'anello, gia' vento forte.
      RingGauge {
        readonly property real wind: root.today ? Weather.windSpeed : (root.info?.wind ?? 0)
        value: wind / 60
        text: Math.round(wind)
        label: "Wind km/h"
      }

      RingGauge {
        readonly property real humidity: root.today ? Weather.humidity : (root.info?.humidity ?? 0)
        value: humidity / 100
        text: Math.round(humidity) + "%"
        label: "Humid"
      }

      RingGauge {
        readonly property real rain: root.info?.rain ?? 0
        value: rain / 100
        text: Math.round(rain) + "%"
        label: "Rain"
      }

      // Scala della percepita: da -10 a 40 gradi.
      RingGauge {
        readonly property real feels: root.today ? Weather.feelsLike : (root.info?.feels ?? 0)
        value: (feels + 10) / 50
        text: Math.round(feels) + "°"
        label: "Feels"
      }
    }
  }
}
