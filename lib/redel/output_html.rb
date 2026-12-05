# Please see the LICENSE file for copyright and distribution information
require 'open3'
require 'tmpdir'
require_relative 'parser'
require_relative 'xhtml'
require_relative 'image'
require_relative 'helpers'

begin
  require 'itextomml'
rescue LoadError
  # optional, formulas are shown as TeX source without it
end

module ReDel
  # Base for outputs that create markup.
  #
  # There is one method per pattern: P_X(data) or P_X(data,node). It yields, where the
  # content of the pattern should be. Patterns without a method only consist of their
  # content. All texts are already escaped.
  class Markup < MarkUS
    include Helpers

    def self::inherited(subclass) #{{{
      super
      subclass.template :tree do
        walk 0, @tree.length
      end
    end #}}}

    def finish_prepare; end
    def finish_output; end

    def render(tree) #{{{
      @tree = tree
      ret = html_! :tree
      finish_output
      ret
    end #}}}

    private

    def walk(from,to) #{{{
      while from < to
        node = @tree[from]
        if node.is_a?(OpenTag)
          content = from + 1
          inner = lambda { walk(content,node.close) }
          if respond_to?(node.type,true)
            method(node.type).arity == 1 ? send(node.type,node.data,&inner) : send(node.type,node.data,node,&inner)
          else
            inner.call
          end
          from = node.close
        elsif node.is_a?(String)
          text_ node
        end
        from += 1
      end
    end #}}}

    # where the text continues after a pattern
    def position(node); @tree[node.close].position_in_markup; end
  end

  class HTML < Markup
    CHARACTERS = {
      '___'   => ' ',
      '...'   => '&#8230;',
      '---'   => '&#8212;',
      '--'    => '&#8211;',
      '->'    => '&#8594;',
      '<-'    => '&#8592;',
      '<='    => '&#8656;',
      '=>'    => '&#8658;',
      '<->'   => '&#8596;',
      '<=>'   => '&#8660;',
      "<-'"   => '&#8629;'
    }

    def initialize #{{{
      @counter = nil
      @reverse = false
    end #}}}

    private

    # called after everything that can be discussed
    def after(node,cls=nil,offset=0); end

    # patterns that only are an element
    {
      'STRONG'       => [:strong],
      'EM'           => [:em],
      'TT'           => [:tt],
      'UNDERLINE'    => [:span,{ :class => 'underline' }],
      'STRIKEOUT'    => [:span,{ :class => 'line-through' }],
      'COMMENT'      => [:span,{ :class => 'urgent' }],
      'RAWHIDE'      => [:span,{ :class => 'invisible' }],
      'RAWHIDELINE'  => [:span,{ :class => 'invisible' }],
      'RAWHIDEBLOCK' => [:div,{ :class => 'invisible' }],
      'UL2' => [:ul], 'UL3' => [:ul], 'OL2' => [:ol], 'OL3' => [:ol],
      'LU1' => [:li], 'LU2' => [:li], 'LU3' => [:li], 'LO2' => [:li], 'LO3' => [:li]
    }.each do |name,element|
      define_method("P_#{name}") { |data,&blk| element_!(*element,&blk) }
    end

    (1..3).each do |level|
      define_method("P_SECTION#{level}") do |data,&blk|
        heading(level,data[1]) unless data.nil?
        blk.call
      end
    end
    def heading(level,text); element_!("h#{level}") { text }; end

    def P_SEPARATOR(data) #{{{
      div_ :class => 'float-off'
      hr_
    end #}}}

    def P_CHARS(data); text_ CHARACTERS[CGI.unescapeHTML(data)]; end

    def P_CODE(data) code(data); end
    def code(text) #{{{
      div_ :class => 'code' do
        text.delete("\r").gsub("\t",'  ').split("\n",-1).each do |line|
          line = ' ' if line == ''
          indent = line[/\A */].length
          em = ((indent + 4) * 0.6).round(1)
          div_(:style => "text-indent:-#{em}em;margin-left:#{em}em") do
            '&#160;' * indent + line[indent..-1].gsub('  ',' &#160;')
          end
        end
        nil
      end
    end #}}}

    def P_P(data,node) #{{{
      blank = blank_lines(data,node)
      div_ do
        yield
        space_ if blank
        after(node,nil,1) if blank.to_i > 0 && node.level == 3
      end
      blank.to_i.times { div_ { '&#160;' } }
    end #}}}
    # after a paragraph, nil if there is nothing to separate it from
    def blank_lines(data,node) #{{{
      following = @tree[node.close+1]
      return if following.nil? || following.is_a?(String)
      return if data == 1 && following.type == 'P_TD'
      if following.level == 2
        before = @tree[node.close-2]
        return if data == 1 && before.is_a?(CloseTag) && before.level == 3 && before.type !~ /^P_([UOD]L1?|TABLE|FORMULA2|TD)$/
        data -= 1 if data > 1
      end
      [data,3].min - 1
    end #}}}

    def P_BLOCKQUOTE(data,node) #{{{
      div_ :class => 'margin-left-huge margin-right-huge' do
        div_ :class => 'margin-left-huge margin-right-huge border important' do
          yield
        end
        nil
      end
    end #}}}

    ### lists

    def P_UL1(data,node) #{{{
      ul_(:class => 'margin-top-zero') { yield }
      after node, 'margin-bottom-huge'
    end #}}}
    def P_COUNTER(data) @counter = data.to_i; end
    def P_REVERSE(data) @reverse = true; end
    def P_OL1(data,node) #{{{
      start = @counter ? (@reverse ? @counter + 1 : @counter - 1) : 0
      @counter = nil
      ol_(:class => 'margin-top-zero', :style => "counter-reset: item #{start};") { yield }
      @reverse = false
      after node, 'margin-bottom-huge'
    end #}}}
    def P_LO1(data) li_(:style => "counter-increment: item #{@reverse ? -1 : 1}") { yield }; end
    def P_DL(data,node) #{{{
      dl_(:class => 'margin-top-zero') { yield }
      after node, 'margin-bottom-huge'
    end #}}}
    def P_LD(data) #{{{
      dt_ { strong_ { data }; nil }
      dd_ { yield }
    end #}}}

    ### links and images

    def P_LINK_CEWEBS(data) a_(:href => data) { yield }; end
    def P_LINK_WEB(data)    a_(:href => data) { yield }; end
    def P_LINK_MAIL(data)   a_(:href => "mailto:#{data}") { yield }; end
    def P_EIMG(data) #{{{
      img_ :src => data[0], :alt => data[1], :title => data[1], :style => data[2].empty? ? nil : data[2]
    end #}}}

    ### formulas and plots

    def P_FORMULA1(data) formula(data); end
    def P_FORMULA2(data,node) formula(data); end
    def formula(tex) #{{{
      if defined?(Itex2MML)
        mathml = Itex2MML::Parser.new.filter(tex.gsub(/\\_/,"\\text{_}")) rescue nil
      end
      if mathml
        span_ { mathml }
      else
        span_(:class => 'monospace') { XHTML::web(tex) }
      end
    end #}}}

    def P_GLE(data) #{{{
      png = Dir.mktmpdir do |dir|
        name = File.join(dir,'plot.png')
        Open3.capture3('gle','-verbosity','0','-safemode','-d','png','-o',name,'-',:stdin_data => data)
        File.binread(name)
      end
      width, height = Image::size(png)
      title = h(data[/title[ \t]+["']([^"']+)["']/,1])
      img_ :src => "data:image/png;base64,#{[png].pack('m0')}", :width => width, :height => height, :alt => title, :title => title
    rescue SystemCallError => e
      puts e.message # gle not installed, or an error in the plot
    end #}}}
  end
end
