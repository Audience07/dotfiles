.pragma library

// Palette matched to the existing waybar style.css:
//   @background #1e1e2e @ 90%  ->  "#E61E1E2E"
//   @foreground #cdd6f4
//   font-family: 'JetBrainsMono Nerd Font'
// The remaining tones are Catppuccin Mocha companions of those two colors.
var bg = "#E61E1E2E"          // alpha(@background, 0.9), same as waybar
var text = "#cdd6f4"          // @foreground
var textDim = "#a6adc8"       // Catppuccin subtext0
var textFaint = "#7f849c"     // Catppuccin overlay1
var blue = "#89b4fa"          // Catppuccin blue (accent)
var blueSoft = "#b4befe"      // Catppuccin lavender (hover accent)
var green = "#a6e3a1"         // Catppuccin green (playing / equalizer)

// Flat translucent fills, all derived from @foreground like waybar's
// alpha(@foreground, 0.2) icon background.
var surfaceBorder = "#40cdd6f4"
var chipHover = "#26cdd6f4"
var cardBg = "#14cdd6f4"
var cardBorder = "#24cdd6f4"
var track = "#313244"         // Catppuccin surface0
var knob = "#cdd6f4"

// waybar uses JetBrainsMono Nerd Font everywhere; Chinese falls back to Noto.
var font = "JetBrainsMono Nerd Font"
var iconFont = "JetBrainsMono Nerd Font"

// Nerd Font glyphs (Material Design Icons). Kept as literal characters on
// purpose: JavaScript \uXXXX escapes cannot encode 5-digit codepoints (U+Fxxxx).
var icons = {
  close: "󰅖",          // md-close
  music: "󰝚",          // md-music
  musicNote: "󰎇",      // md-music_note
  play: "󰐊",           // md-play
  pause: "󰏤",          // md-pause
  previous: "󰒮",      // md-skip_previous
  next: "󰒭",          // md-skip_next
  volumeHigh: "󰕾",    // md-volume_high
  volumeMedium: "󰖀",  // md-volume_medium
  volumeLow: "󰕿",     // md-volume_low
  volumeMute: "󰖁",    // md-volume_off
  calendar: "󰃶"       // md-calendar_today
}

function pad2(value) {
  return value < 10 ? "0" + value : "" + value
}

function formatTime(totalSeconds) {
  if (!isFinite(totalSeconds) || totalSeconds < 0)
    totalSeconds = 0
  var seconds = Math.floor(totalSeconds)
  var minutes = Math.floor(seconds / 60)
  return pad2(Math.floor(minutes / 60)) + ":" + pad2(minutes % 60)
}

function clamp(value, low, high) {
  return Math.max(low, Math.min(high, value))
}
