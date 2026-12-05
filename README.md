# ReDel

A **Re**cursive **Del**imiter Parser for markup languages. It accepts any input: whatever
it does not recognize is plain text.

ReDel started as the parser of Didaktiki, the wiki of CEWebS, and was extracted from there.
Some traces are left, e.g. `CEWebS://` links in the simple grammar.

It contains a grammar for simple wiki texts (headings, lists, emphasis, links, code, ...), and
an output that creates HTML. The text has to be HTML-escaped (`&`, `<`, `>`, `"`, but not `'`).

```ruby
require 'redel'

ReDel::Simple.parse("some '''bold''' text").output(ReDel::HTML.new)
```

Formulas are shown as TeX without the gem `itextomml`. Plots need `gle` and ImageMagick.

## Own languages

```ruby
require 'redel'

class Language < ReDel::Grammar
  P_STRONG = Pattern.new('P_STRONG', /\*/, /\*/)
  P_EM     = Pattern.new('P_EM', /_/, /_/)

  ROOT      = [ P_STRONG, P_EM ]
  GP_STRONG = [ P_EM ]
end

class Text < ReDel::Output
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
* For markup inherit from `ReDel::Markup`, or from `ReDel::HTML` in order to
  change or extend it. There is one method per pattern, which uses
  [markus](https://github.com/etm/markus) and yields for its content:

  ```ruby
  class Mine < ReDel::HTML
    def P_STRONG(data) b_(:class => 'mine') { yield }; end
  end
  ```

## Why not a PEG parser?

Robustness. Wiki texts are written by people, and contain mistakes. A PEG describes valid
input: a text that does not match is a syntax error, unless the grammar has fallback rules
for everything that can go wrong.

ReDel needs no such rules. A start without an end is plain text, and as the end of a pattern
is searched before its content is parsed, a mistake inside of a pattern can not break the
pattern around it. With the language from above:

```ruby
Language.parse('*a _b* c_').output(Text.new)
# => <b>a _b</b> c_
```

The price: the first end wins, even if it is part of a nested pattern. For languages where
mistakes should be reported, e.g. programming languages, a PEG parser is the better choice.

## License

GPL-3.0-or-later, see LICENSE.
