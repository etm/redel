# Redel

A **re**cursive **del**imiter parser for markup languages. It accepts any input: whatever
it does not recognize is plain text.

Redel started as the parser of Didaktiki, the wiki of CEWebS, and was extracted from there.
Some traces are left, e.g. `CEWebS://` links in the simple grammar.

It contains a grammar for simple wiki texts (headings, lists, emphasis, links, code, ...), and
an output that creates HTML. The text has to be HTML-escaped (`&`, `<`, `>`, `"`, but not `'`).

```ruby
require 'redel'

Redel::Simple.parse("some '''bold''' text").output(Redel::HTML.new)
```

Formulas are shown as TeX without the gem `itextomml`. Plots need `gle` and ImageMagick.

## Own languages

```ruby
require 'redel'

class Language < Redel::Grammar
  P_STRONG = Pattern.new('P_STRONG', /\*/, /\*/)
  P_EM     = Pattern.new('P_EM', /_/, /_/)

  ROOT      = [ P_STRONG, P_EM ]
  GP_STRONG = [ P_EM ]
end

class Text < Redel::Output
  def mOP_STRONG(data) '<b>'; end
  def mCP_STRONG(data) '</b>'; end
  def mOP_EM(data) '<i>'; end
  def mCP_EM(data) '</i>'; end
end

Language.parse('some *bold _and italic_* text').output(Text.new)
# => some <b>bold <i>and italic</i></b> text
```

## Grammar

* A `Pattern` has a name, a start, and an end. With `true` as last parameter it has to
  start at the beginning of a line.
* `ROOT` contains the patterns of the first level, `G` + name the patterns that are
  allowed inside of a pattern.
* The optional method `m` + name gets start, content, and end of a pattern. It returns the
  content that is parsed further, and can set `@tree.last.data`.

## Output

* `mO` + name returns the text for the opening, `mC` + name for the closing tag. Both get
  the data of the pattern.
* `mP` + name is called by `prepare`, for everything that has to be known before the output
  starts: `Language.parse(text).prepare(output).output(output)`
* Outputs with a method `render` get the whole tree instead.
* For markup inherit from `Redel::Markup`, or from `Redel::HTML` in order to
  change or extend it. There is one method per pattern, which uses
  [markus](https://github.com/etm/markus) and yields for its content:

  ```ruby
  class Mine < Redel::HTML
    def P_STRONG(data) b_(:class => 'mine') { yield }; end
  end
  ```

## License

GPL-3.0-or-later, see LICENSE.
