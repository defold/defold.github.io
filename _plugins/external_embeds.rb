# frozen_string_literal: true

module Defold
  # Imported tutorials and older posts contain raw iframes. Make them inert
  # during the build, before the browser can request the frame's contents.
  module ExternalEmbeds
    PROVIDERS = {
      "www.youtube.com" => ["YouTube", "video"],
      "www.youtube-nocookie.com" => ["YouTube", "video"],
      "store.steampowered.com" => ["Steam", "widget"],
      "wavedash.com" => ["Wavedash", "game"],
      "063ae443.sibforms.com" => ["Brevo", "newsletter form"]
    }.freeze
    FRAME = %r{<iframe\b[^>]*?\ssrc=["'](https://([^/"']+)/[^"']*)["'][^>]*>\s*</iframe>}i

    def defer_external_embeds(html)
      html.gsub(FRAME) do |frame|
        url, host = Regexp.last_match.captures
        provider, kind = PROVIDERS[host]
        next frame unless provider

        recipients = provider == "Brevo" ? "Brevo and Google reCAPTCHA" : provider
        <<~HTML
          <div class="external-embed" lang="en" data-pagefind-ignore>
            <a class="button" href="#{url}" target="_blank" rel="noopener noreferrer">Load #{provider} #{kind}</a>
            <span>#{recipients} will receive your IP address and may use cookies.</span>
            <template>#{frame}</template>
          </div>
        HTML
      end
    end
  end
end

Liquid::Template.register_filter(Defold::ExternalEmbeds)
