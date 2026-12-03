# frozen_string_literal: true

require_relative 'test_helper'
require 'nokolexbor'

class CookbookHeadingsTest < Minitest::Test
  def test_recipes_have_one_page_title_without_repeating_it_in_the_body
    recipes = TestHelpers.built_site.all_pages.select do |page|
      page.respond_to?(:collection) && page.collection == 'cookbook'
    end
    refute_empty recipes

    recipes.each do |recipe|
      html = TestHelpers.read_output("#{recipe.url.delete_prefix('/')}index.html")
      headings = Nokolexbor::HTML(html).css('h1')
      assert_equal 1, headings.size, "#{recipe.url} must render its title only once"
      assert_equal recipe.title, headings.first.text.strip
    end
  end
end
