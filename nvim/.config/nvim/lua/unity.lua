--- Unity project support that has to exist before any buffer opens: file
--- types for Unity's assets and the server socket the Unity editor package
--- (com.walcht.ide.neovim) sends open-file requests to.
local M = {}

-- must match the package's server socket setting in Unity's External Tools
M.socket = '/tmp/nvimsocket'

-- unityyaml keeps yamlls, yamllint and prettier off editor-serialized assets
local serialized_assets = {
  'anim',
  'asset',
  'controller',
  'cubemap',
  'flare',
  'guiskin',
  'lighting',
  'mask',
  'mat',
  'meta',
  'mixer',
  'overrideController',
  'physicMaterial',
  'physicsMaterial2D',
  'playable',
  'prefab',
  'preset',
  'renderTexture',
  'signal',
  'spriteatlas',
  'terrainlayer',
  'unity',
}

local function add_filetypes()
  local extension = {
    asmdef = 'json',
    asmref = 'json',
    inputactions = 'json',
    cginc = 'hlsl',
    compute = 'hlsl',
    hlsl = 'hlsl',
    hlslinc = 'hlsl',
    raytrace = 'hlsl',
    shader = 'shaderlab',
    uss = 'css',
    uxml = 'xml',
  }
  for _, ext in ipairs(serialized_assets) do
    extension[ext] = 'unityyaml'
  end
  vim.filetype.add { extension = extension }

  -- ShaderLab has no parser of its own; its HLSLPROGRAM blocks are most of the file
  vim.treesitter.language.register('hlsl', 'shaderlab')
  vim.treesitter.language.register('yaml', 'unityyaml')
end

--- Unity project root containing `path`, or nil outside a Unity project.
function M.root(path)
  return vim.fs.root(path or vim.fn.getcwd(), 'ProjectSettings/ProjectVersion.txt')
end

local function socket_in_use()
  local ok, chan = pcall(vim.fn.sockconnect, 'pipe', M.socket, { rpc = true })
  if ok and chan > 0 then
    vim.fn.chanclose(chan)
    return true
  end
  return false
end

-- the first Neovim opened in a Unity project owns the socket; later ones leave it
local function listen()
  if not M.root() or socket_in_use() then
    return
  end
  -- a crashed Neovim leaves its socket file behind, and serverstart refuses an existing path
  os.remove(M.socket)
  local ok, err = pcall(vim.fn.serverstart, M.socket)
  if not ok then
    vim.notify('Unity: cannot listen on ' .. M.socket .. ': ' .. err, vim.log.levels.WARN)
  end
end

function M.setup()
  add_filetypes()
  listen()
end

return M
-- vim: ts=2 sts=2 sw=2 et
