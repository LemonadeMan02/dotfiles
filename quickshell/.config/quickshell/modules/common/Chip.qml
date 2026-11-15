// Chip.qml
import QtQuick
import "../../services"


Pill {
  id: root

  // "solid" | "inverse" | "accent": ogni variante porta la sua coppia sfondo + testo.
  property string variant: "solid"

  radius:   Theme.radiusS
  paddingH: Theme.spacingM
  paddingV: Theme.spacingXs
  spacing:  Theme.spacingS

  // Riempie la pill della barra: niente chip bassi che galleggiano nel vuoto.
  fixedHeight: Theme.chipHeight

  bgNormal: variant === "accent" ? Theme.surfaceAccent
          : variant === "inverse"  ? Theme.surfaceInverse
          : Theme.surfaceSolid

  bgHover:  variant === "accent" ? Theme.surfaceAccentHover
          : variant === "inverse"  ? Theme.surfaceInverseHover
          : Theme.surfaceHover

  // Prima accent usava onInverse: coppia sbagliata, invisibile solo con Catppuccin.
  foreground:    variant === "accent" ? Theme.onSurfaceAccent
               : variant === "inverse"  ? Theme.onInverse
               : Theme.foreground

  foregroundDim: variant === "accent" ? Theme.onSurfaceAccentDim
               : variant === "inverse"  ? Theme.onInverseDim
               : Theme.foregroundDim
}
