# frozen_string_literal: true
#
# {% gbros_tokens_root %} prints the font @import and the :root custom properties from
# assets/css/gbros-tokens.css, without its element and class rules.
#
# Used by toolkit/docs/brand.css: the DocFX docs need the brand colours, type and fonts,
# but the token file's h1/p/code/a/body rules would restyle DocFX (and break its light theme).
# Reading the file at build time keeps the design-system tokens the single source.

module Gbros
  class TokensRootTag < Liquid::Tag
    def render(context)
      site = context.registers[:site]
      path = File.join(site.source, "assets", "css", "gbros-tokens.css")
      css = File.read(path, encoding: "utf-8")
      imports = css.scan(/^@import\s+url\([^)]*\)[^;]*;/)
      root = css[/^:root\s*\{.*?^\}/m]
      raise "gbros_tokens_root: no :root block in #{path}" unless root

      (imports + [root]).join("\n\n")
    end
  end
end

Liquid::Template.register_tag("gbros_tokens_root", Gbros::TokensRootTag)
