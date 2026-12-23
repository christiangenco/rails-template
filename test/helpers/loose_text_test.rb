require "test_helper"

# A text with a quote, a double quote and a script tag stays text in each of them.
class LooseTextTest < ActionView::TestCase
  include CopyHelper
  include UiHelper
  include RailsIcons::Helpers::IconHelper

  LOOSE = %(it's a "test" <script>alert(1)</script> \\).freeze

  def parsed(html) = Nokogiri::HTML5.fragment(html)

  test "copy_btn: the labels are text, and the value is one JSON string in the script" do
    button = parsed(copy_btn(LOOSE, text: LOOSE, copied_text: LOOSE))

    assert_empty button.css("script")
    assert_equal [ LOOSE, LOOSE ], button.css("span > span").map(&:text)
    assert_equal %w[type class x-data @click], button.at_css("button").attribute_nodes.map(&:name)
    copy = JSON.parse(button.at_css("button")["x-data"]).fetch("copy")
    written = copy[/\Anavigator\.clipboard\.writeText\((".*")\); copied = true; setTimeout/, 1]
    assert_equal LOOSE, JSON.parse(written)
  end

  test "copy_btn: the selector is one JSON string too" do
    copy = JSON.parse(parsed(copy_btn(nil, from: LOOSE)).at_css("button")["x-data"]).fetch("copy")
    assert_equal LOOSE, JSON.parse(copy[/querySelector\((".*")\)\.textContent/, 1])
  end

  test "sortable_th: the label is text" do
    controller.request.path_parameters = { controller: "posts", action: "index", team_id: 1 }
    cell = parsed("<table><tr>#{sortable_th(LOOSE, "name")}</tr></table>")

    assert_empty cell.css("script")
    assert_equal LOOSE, cell.at_css("th a").text
  end

  test "filterable_th: the label is text, and the settings are JSON inside one attribute" do
    cell = parsed("<table><tr>#{filterable_th(LOOSE, LOOSE, column: "name", type: :enum, values: [ LOOSE ])}</tr></table>")

    assert_empty cell.css("script")
    assert_equal LOOSE, cell.at_css("th button span span").text
    box = cell.at_css("th > div")
    assert_equal %w[x-data class], box.attribute_nodes.map(&:name)
    settings = JSON.parse(box["x-data"][/\AcolumnFilter\((.*)\)\z/m, 1])
    assert_equal({ "column" => "name", "type" => "enum", "sortKey" => LOOSE, "values" => [ LOOSE ] }, settings)
  end
end
