require 'minitest/autorun'
require_relative '../lib/redel'

class TestHTML < Minitest::Test
  def simple(text) Redel::Simple.parse(text).output(Redel::HTML.new); end

  def test_inline
    assert_equal "<div><strong>a</strong> <em>b</em> &lt;c&gt; &#8594;&#160;</div>", simple("'''a''' ''b'' &lt;c&gt; -&gt;")
    assert_equal '<div><a href="http://a.b/c">d</a>&#160;</div>', simple('[http://a.b/c|d]')
  end

  def test_heading_and_paragraphs
    assert_equal '<h1>A</h1><div>b&#160;</div><div>&#160;</div><div>c&#160;</div>', simple("== A\nb\n\nc")
  end

  def test_lists
    out = simple("* a\n** b\n")
    assert_equal 2, out.scan('<ul').length
    assert_equal out.scan('<li').length, out.scan('</li>').length
    assert_includes simple("# a\n# b"), 'counter-increment: item 1'
  end

  def test_code
    assert_includes simple(" a &amp; b\n   c"), '&#160;&#160;c</div>'
  end
end
