require "test_helper"

class MarkdownRendererTest < ActiveSupport::TestCase
  test "renders common markdown structure" do
    html = MarkdownRenderer.render(<<~MARKDOWN)
      **Current:** 21.5°C

      - Light rain
      - Light wind

      [Forecast](https://example.com/forecast)
    MARKDOWN

    assert_includes html, "<strong>Current:</strong>"
    assert_includes html, "<ul>"
    assert_includes html, '<a href="https://example.com/forecast">Forecast</a>'
  end

  test "removes raw html and unsafe links" do
    html = MarkdownRenderer.render('<script>alert("no")</script> [Bad](javascript:alert(1))')

    assert_not_includes html, "<script>"
    assert_not_includes html, "javascript:"
  end
end
