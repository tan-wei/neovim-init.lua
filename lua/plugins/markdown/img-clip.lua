---@type LazyPluginSpec
local M = {
  "HakonHarnes/img-clip.nvim",
  ft = { "markdown", "typst", "tex", "plaintex" },
  cmd = { "PasteImage", "PasteImg" },
}

local function doc_stem_dir()
  local stem = vim.fn.expand "%:t:r"
  return stem ~= "" and stem or "assets"
end

M.opts = {
  default = {
    dir_path = doc_stem_dir,
    file_name = "%Y-%m-%d-%H-%M-%S",
    relative_to_current_file = true,
    relative_template_path = true,
    prompt_for_file_name = true,
    show_dir_path_in_prompt = true,
    insert_mode_after_paste = false,
    download_images = false,
    drag_and_drop = {
      enabled = false,
    },
  },
  filetypes = {
    markdown = {
      url_encode_path = true,
      template = "![$CURSOR](./$FILE_PATH)",
    },
    typst = {
      url_encode_path = false,
      template = [[
#figure(
  image("./$FILE_PATH", width: 80%),
  caption: [$CURSOR],
) <fig-$LABEL>
]],
    },
    tex = {
      url_encode_path = false,
      template = [[
\begin{figure}[htbp]
  \centering
  \includegraphics[width=0.8\textwidth]{./$FILE_PATH}
  \caption{$CURSOR}
  \label{fig:$LABEL}
\end{figure}
]],
    },
    plaintex = {
      url_encode_path = false,
      template = [[
\begin{figure}[htbp]
  \centering
  \includegraphics[width=0.8\textwidth]{./$FILE_PATH}
  \caption{$CURSOR}
  \label{fig:$LABEL}
\end{figure}
]],
    },
  },
}

M.config = function(_, opts)
  require("img-clip").setup(opts)

  vim.api.nvim_create_user_command("PasteImg", function()
    require("img-clip").paste_image()
  end, { desc = "Paste image from system clipboard" })
end

return M
