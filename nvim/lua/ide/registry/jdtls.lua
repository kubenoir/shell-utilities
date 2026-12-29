-- The Mason registry downloads a snapshot of jdtls, and Eclipse deletes those after a while.
-- This is the same version from the permanent milestone directory.
local milestones = 'https://download.eclipse.org/jdtls/milestones/{{ version | strip_prefix "v" }}/'

local function download(targets, config)
  return {
    target = targets,
    files = {
      ['jdtls.tar.gz'] = milestones .. 'jdt-language-server-{{ version | strip_prefix "v" }}-202612071418.tar.gz',
      ['lombok.jar'] = 'https://projectlombok.org/downloads/lombok-1.18.46.jar',
    },
    config = config,
  }
end

return {
  schema = 'registry+v1',
  name = 'jdtls',
  description = 'Java language server',
  homepage = 'https://github.com/eclipse-jdtls/eclipse.jdt.ls',
  licenses = { 'EPL-2.0' },
  languages = { 'Java' },
  categories = { 'LSP' },
  source = {
    id = 'pkg:generic/eclipse/eclipse.jdt.ls@v1.64.0',
    download = {
      download('linux', 'config_linux/'),
      download({ 'darwin_x64', 'darwin_arm64' }, 'config_mac/'),
    },
  },
  bin = { jdtls = 'python:bin/jdtls' },
  share = { ['jdtls/lombok.jar'] = 'lombok.jar' },
}
