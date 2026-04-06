-- Lumen Teal theme for NvChad / base46 (light cream workbench, teal + coral accents).
local M = {}

M.base_30 = {
  white = "#17251f",
  darker_black = "#f2ede4",
  black = "#faf6ee",
  black2 = "#fffcf8",
  one_bg = "#f2ede4",
  one_bg2 = "#ede6db",
  one_bg3 = "#e3dbce",
  grey = "#5b6a63",
  grey_fg = "#5b6a63",
  grey_fg2 = "#6b7770",
  light_grey = "#7b8a83",
  red = "#b44328",
  baby_pink = "#b94325",
  pink = "#c25a3f",
  line = "#e3dbce",
  green = "#2f7c57",
  vibrant_green = "#3b916c",
  blue = "#2f6f8f",
  nord_blue = "#2a7f9a",
  yellow = "#a56a16",
  sun = "#b7791f",
  purple = "#8b4e70",
  dark_purple = "#74405e",
  teal = "#0f766e",
  orange = "#b94325",
  cyan = "#1f7f78",
  statusline_bg = "#143a33",
  lightbg = "#fffcf8",
  pmenu_bg = "#fcebe3",
  folder_bg = "#0f766e",
}

M.base_16 = {
  base00 = "#fffcf8",
  base01 = "#faf6ee",
  base02 = "#f2ede4",
  base03 = "#5b6a63",
  base04 = "#3e4e47",
  base05 = "#17251f",
  base06 = "#17251f",
  base07 = "#17251f",
  base08 = "#b44328",
  base09 = "#b94325",
  base0A = "#a56a16",
  base0B = "#2f7c57",
  base0C = "#0f766e",
  base0D = "#2f6f8f",
  base0E = "#8b4e70",
  base0F = "#8b4e70",
}

M.type = "light"
M = require("base46").override_theme(M, "lumen")
return M
