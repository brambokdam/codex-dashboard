class MarkdownRenderer
  ALLOWED_TAGS = %w[
    a blockquote br code del em h1 h2 h3 h4 h5 h6 hr img input li ol p pre
    strong table tbody td th thead tr ul
  ].freeze
  ALLOWED_ATTRIBUTES = %w[alt checked class disabled href src start title type].freeze

  def self.render(markdown)
    html = Commonmarker.to_html(
      markdown.to_s,
      options: { render: { hardbreaks: false, unsafe: false } },
      plugins: { syntax_highlighter: nil }
    )

    ActionController::Base.helpers.sanitize(
      html,
      tags: ALLOWED_TAGS,
      attributes: ALLOWED_ATTRIBUTES
    )
  end
end
