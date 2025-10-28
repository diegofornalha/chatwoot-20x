# Configuração temporária para contornar problema de assets
# Remove verificação de Vite manifest

require 'fileutils'
require 'json'

# Criar estrutura de diretórios necessários
FileUtils.mkdir_p('/app/public/vite/.vite')
FileUtils.mkdir_p('/app/public/vite/assets')
FileUtils.mkdir_p('/app/public/vite-dev/.vite') rescue nil

# Criar manifest mínimo
manifest = {
  "dashboard/v3app.js" => {
    "file" => "assets/v3app.js",
    "imports" => [],
    "css" => ["assets/v3app.css"]
  }
}

# Salvar manifest
File.write('/app/public/vite/.vite/manifest.json', manifest.to_json)
File.write('/app/public/vite/manifest.json', manifest.to_json)
File.write('/app/public/vite-dev/.vite/manifest.json', manifest.to_json) rescue nil
File.write('/app/public/vite-dev/manifest.json', manifest.to_json) rescue nil

# Criar arquivos vazios para evitar 404
FileUtils.touch('/app/public/vite/assets/v3app.js')
FileUtils.touch('/app/public/vite/assets/v3app.css')

puts "Estrutura de assets criada"