require 'minitest/autorun'
require_relative '../lib/redel'

class TestParser < Minitest::Test
  class Language < ReDel::Grammar
    P_STRONG = Pattern.new('P_STRONG', /\*/, /\*/)
    P_EM     = Pattern.new('P_EM', /_/, /_/)
    P_LINE   = Pattern.new('P_LINE', /> /, /\n|\z/, true)

    ROOT      = [ P_LINE, P_STRONG, P_EM ]
    GP_STRONG = [ P_EM ]

    def mP_LINE(ts,ti,te)
      @tree.last.data = ti.length
      ti
    end
  end

  class Text < ReDel::Output
    attr_reader :lines
    def mPP_LINE(data) (@lines ||= []) << data; end
    def mOP_LINE(data) "<p #{data}>"; end
    def mCP_LINE(data) '</p>'; end
    def mOP_STRONG(data) '<b>'; end
    def mCP_STRONG(data) '</b>'; end
    def mOP_EM(data) '<i>'; end
    def mCP_EM(data) '</i>'; end
  end

  class Tree
    def render(tree) tree.length; end
  end

  def out(text) Language.parse(text).output(Text.new); end

  def test_nested
    assert_equal 'some <b>bold <i>and italic</i></b> text', out('some *bold _and italic_* text')
  end

  def test_not_allowed_inside
    assert_equal '<i>a *b*</i>', out('_a *b*_')
  end

  def test_unfinished
    assert_equal 'a * b', out('a * b')
  end

  def test_beginning_of_line
    assert_equal "<p 1>a</p>b > c", out("> a\nb > c")
  end

  def test_prepare
    output = Text.new
    Language.parse("> a\n> bcd").prepare(output)
    assert_equal [1,3], output.lines
  end

  def test_simple
    assert_equal '<b>a</b> <i>b</i>', ReDel::Simple.parse("'''a''' ''b''").output(Text.new)
  end

  def test_render
    assert_equal 3, Language.parse('*a*').output(Tree.new)
  end
end
