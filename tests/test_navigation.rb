# frozen_string_literal: true

require "jekyll"
require "minitest/autorun"
require_relative "../_plugins/navigation"

class NavigationTest < Minitest::Test
  Site = Struct.new(:data, :pages)
  Page = Struct.new(:url, :data)

  def test_manual_links_preserve_translations_fragments_and_repeated_sections
    intro = { "name" => "Intro", "path" => "/manuals/intro", "locales" => %w[en fr] }
    setup = { "name" => "Setup", "path" => "/manuals/setup", "languages" => %w[en fr] }
    external = { "name" => "Extension", "path" => "/extension#setup", "locales" => [] }
    sections = [
      { "name" => "Basics", "items" => [intro, setup, external] },
      { "name" => "Tools", "items" => [setup] }
    ]
    data = {
      "localeindex" => [{ "locale" => "fr", "urlprefix" => "fr" }],
      "localized_urls" => { "fr" => { "/manuals/intro" => "/fr/manuals/intro/", "/manuals/setup" => "/fr/manuals/setup/" } },
      "learnindex" => { "navigation" => { "manuals" => sections } }
    }
    first = Page.new("/fr/manuals/intro/", { "layout" => "manual", "locale" => "fr" })
    current = Page.new("/fr/manuals/setup/", { "layout" => "manual", "locale" => "fr" })
    extension = Page.new("/extension/", { "title" => "Extension manual" })
    Defold::NavigationGenerator.new.generate(Site.new(data, [first, current, extension]))

    assert_nil first.data["previous_manual"]
    assert_equal "/fr/manuals/setup/", first.data["next_manual"]["link"]
    assert_equal "Tools", current.data["current_manual"]["section"]
    assert_equal "/fr/manuals/intro/", current.data["previous_manual"]["link"]
    assert_equal "Intro", current.data["previous_manual"]["title"]
    following = current.data["next_manual"]
    assert_equal "/extension#setup", following["link"]
    assert_equal "Extension (English)", following["label"]
    assert_equal "Extension manual", following["title"]
    assert_nil following["locales"]
  end

  def test_groups_preserve_catalog_order_within_categories_and_tutorial_overrides
    tutorials = [
      { "name" => "Shaders for Beginners", "tags" => %w[onboarding rendering] },
      { "name" => "First steps", "tags" => %w[onboarding gameplay] },
      { "name" => "Lighting", "tags" => %w[rendering] }
    ]
    examples = [{ "category" => "sprites" }, { "category" => "audio" }]
    data = {
      "learnindex" => { "navigation" => { "tutorials" => tutorials } },
      "examplesindex" => examples
    }
    Defold::NavigationGenerator.new.generate(Site.new(data, []))

    assert_equal %w[getting-started rendering], data["tutorial_groups"].map { |group| group["key"] }
    assert_equal [tutorials.first, tutorials.last], data["tutorial_groups"].last["items"]
    assert_equal %w[audio sprites], data["example_categories"].map { |group| group["name"] }
  end

  def test_manual_navigation_uses_available_pages_and_their_localized_titles
    items = [
      { "name" => "Intro", "path" => "/manuals/intro/#setup" },
      { "name" => "Editor", "path" => "/manuals/editor", "locales" => %w[en ru] }
    ]
    data = {
      "localeindex" => [{ "locale" => "en" }, { "locale" => "ru", "urlprefix" => "ru" }],
      "i18n" => { "ru" => { "docs" => { "english" => "на английском" } } },
      "localized_urls" => { "ru" => { "/manuals/intro" => "/ru/manuals/intro/" } },
      "manual_fragments" => { "/manuals/intro/#setup" => { "ru" => "настройка" } },
      "learnindex" => { "navigation" => { "manuals" => [{ "name" => "Basics", "items" => items }] } }
    }
    pages = [
      Page.new("/manuals/intro/", { "title" => "Introduction" }),
      Page.new("/ru/manuals/intro/", { "title" => "Введение" })
    ]
    Defold::NavigationGenerator.new.generate(Site.new(data, pages))

    translated, missing = data["manual_sections"]["ru"].first["items"]
    assert_equal "/ru/manuals/intro/#настройка", translated["link"]
    assert_equal "Введение", translated["title"]
    assert_equal "Введение", translated["label"]
    assert_equal "/manuals/editor", missing["link"]
    assert_equal "Editor (на английском)", missing["label"]
    assert_equal "Intro", data["manual_sections"]["en"].first["items"].first["label"]
  end

  def test_manual_shortcuts_aliases_and_unlisted_pages
    items = [
      { "name" => "Debugger", "path" => "/manuals/debug/#run" },
      { "name" => "PS4", "path" => "/manuals/sony" },
      { "name" => "PS5", "path" => "/manuals/sony" },
      { "name" => "Xbox", "path" => "/manuals/xbox" }
    ]
    data = {
      "localeindex" => [{ "locale" => "fr" }],
      "localized_urls" => { "fr" => { "/manuals/debug" => "/fr/manuals/debug/", "/manuals/sony" => "/fr/manuals/sony/" } },
      "learnindex" => { "navigation" => { "manuals" => [{ "name" => "Tools", "items" => items }] } }
    }
    debug = Page.new("/fr/manuals/debug/", { "title" => "Débogage", "toc" => [{ "anchor" => "run", "title" => "Débogueur" }] })
    current = Page.new("/fr/manuals/sony/", { "layout" => "manual", "locale" => "fr", "title" => "Consoles Sony" })
    unlisted = Page.new("/fr/old/manuals/sony/", { "layout" => "manual", "locale" => "fr" })
    Defold::NavigationGenerator.new.generate(Site.new(data, [debug, current, unlisted]))

    labels = data["manual_sections"]["fr"].first["items"].map { |manual| manual["label"] }
    assert_equal ["Débogueur", "PS4", "PS5", "Xbox (English)"], labels
    assert_equal "Débogueur", current.data["previous_manual"]["title"]
    assert_equal "/manuals/xbox", current.data["next_manual"]["link"]
    assert_nil unlisted.data["current_manual"]
    assert_nil unlisted.data["previous_manual"]
    assert_nil unlisted.data["next_manual"]
  end
end
