require "test_helper"

# The import map and the script tags name only our own files.
class OwnScriptsTest < ActionDispatch::IntegrationTest
  test "the import map and the shim tag point to files we serve" do
    map = JSON.parse(Rails.application.importmap.to_json(resolver: ActionController::Base.helpers)).fetch("imports")
    assert_empty map.values.grep_v(%r{\A/(?!/)})

    files = map.values_at("alpinejs", "@alpinejs/collapse", "alpine-turbo-drive-adapter").compact
    files << ActionController::Base.helpers.javascript_path("es-module-shims")
    files.each do |file|
      get file
      assert_response :success, file
    end
  end

  test "no view loads a script from another host" do
    Rails.root.glob("app/views/**/*.erb").each do |view|
      refute_match %r{<script[^>]*\ssrc=["'](https?:)?//(?![\w.-]*gxb\.vc)}, view.read, view.to_s
    end
  end

  test "the own copies are the files in SOURCES.md" do
    folder = Rails.root.join("vendor/javascript")
    listed = folder.join("SOURCES.md").read.scan(/^\| (\S+\.js) \|.*?\| (\h{64}) \|/).to_h
    assert_equal folder.glob("*.js").map { |file| file.basename.to_s }.sort, listed.keys.sort
    listed.each { |name, sum| assert_equal sum, Digest::SHA256.file(folder.join(name)).hexdigest, name }
  end
end
