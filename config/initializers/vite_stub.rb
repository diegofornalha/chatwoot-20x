# Stub para desabilitar Vite em ambientes sem assets compilados
if ENV['DISABLE_VITE'] == 'true'
  module ViteHelpers
    def vite_client_tag
      ''
    end

    def vite_javascript_tag(name, **options)
      javascript_include_tag("/packs/#{name}.js", **options)
    rescue
      ''
    end

    def vite_stylesheet_tag(name, **options)
      stylesheet_link_tag("/packs/#{name}.css", **options)
    rescue
      ''
    end

    def vite_asset_path(name, **options)
      "/packs/#{name}"
    end
  end

  ActionView::Base.send(:include, ViteHelpers) if defined?(ActionView::Base)
end