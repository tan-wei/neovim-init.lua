---@type LazyPluginSpec
local M = {
  "heritage-themes/heritage-themes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "heritage-ainu-kaparamip-dark",
    "heritage-aizome-kachi-dark",
    "heritage-bengal-baluchari-dark",
    "heritage-danqing-ink-dark",
    "heritage-edo-cha-dark",
    "heritage-gujarat-navratri-dark",
    "heritage-hmong-batik-dark",
    "heritage-holi-night",
    "heritage-kalaallisuut-qernertoq-dark",
    "heritage-kalamkari-indigo-dark",
    "heritage-kashubia-zemia-dark",
    "heritage-kerala-backwaters-dark",
    "heritage-lowicz-wycinanka-dark",
    "heritage-maramures-zadie-dark",
    "heritage-maya-corte-dark",
    "heritage-morocco-majorelle-dark",
    "heritage-morocco-marrakech-dark",
    "heritage-morocco-zellige-dark",
    "heritage-mudhif-qir-dark",
    "heritage-mughal-night",
    "heritage-ndebele-nzima-dark",
    "heritage-peru-kulli-dark",
    "heritage-peru-puka-dark",
    "heritage-podhale-klobuk-dark",
    "heritage-punjab-phulkari-dark",
    "heritage-rajasthan-blue-city-dark",
    "heritage-sardinia-orbace-dark",
    "heritage-shaker-prussian-dark",
    "heritage-shuimo-night",
    "heritage-tamil-kolam-dark",
    "heritage-wixarika-haramara-dark",
    "heritage-wuxing-night",
    "heritage-yolngu-galawu-dark",
    "heritage-zalipie-sadza-dark",
    "heritage-zlotnica-aksamit-dark",
  }
end

return M
