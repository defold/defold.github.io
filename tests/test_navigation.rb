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
      "learnindex" => { "navigation" => { "manuals" => sections } }
    }
    first = Page.new("/fr/manuals/intro/", { "layout" => "manual", "locale" => "fr" })
    current = Page.new("/fr/manuals/setup/", { "layout" => "manual", "locale" => "fr" })
    extension = Page.new("/extension/", { "title" => "Extension manual" })
    Defold::NavigationGenerator.new.generate(Site.new(data, [first, current, extension]))

    assert_nil first.data["previous_manual"]
    assert_equal "/fr/manuals/setup", first.data["next_manual"]["link"]
    assert_equal "Tools", current.data["current_manual"]["section"]
    assert_equal "/fr/manuals/intro", current.data["previous_manual"]["link"]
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
end
