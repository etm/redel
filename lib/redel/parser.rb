# Please see the LICENSE file for copyright and distribution information
require 'strscan'

module ReDel
  class OpenTag
    attr_reader :type, :level
    attr_accessor :data, :close
    def initialize(type,level)
      @type = type
      @data = nil
      @close = -1
      @level = level
    end
  end
  class CloseTag
    attr_reader :type, :open, :position_in_markup, :level
    def initialize(type,open,position_in_markup,level)
      @type = type
      @open = open
      @position_in_markup = position_in_markup # in bytes
      @level = level
    end
  end

  class TagError < StandardError; end
  class TagSkipError < StandardError; end
  class TagContentSkipError < StandardError; end

  class Output
    def finish_prepare
    end
    def finish_output
      ''
    end
    def string(data)
      data
    end
  end

  class Grammar
    attr_reader :tree # a list which pretends to be a tree :-)

    class Pattern
      attr_reader :type, :pstart, :pend, :bol, :anchored
      def initialize(type, pstart, pend, bol=false)
        @type = type
        @pstart = pstart
        @pend = pend
        @bol = bol
        @anchored = pend.source.match?(/(?<!\[)\^/)
      end
    end

    def initialize
      @tree = []
    end

    def self::parse(text)
      new.parse(text)
    end

    def parse(text) #{{{
      gparse(text,grammar('ROOT'))
      self
    end #}}}

    # outputs either create text from opening and closing tags (Output), or have a
    # method render that gets the tree
    def output(output) #{{{
      return output.render(@tree) if output.respond_to?(:render)
      out = +''
      skip = {}
      @tree.each_with_index do |c,i|
        next if skip[i]
        begin
          name, data = case c
            when String;   ['string',c]
            when OpenTag;  ['mO' + c.type,c.data]
            when CloseTag; ['mC' + c.type,@tree[c.open].data]
          end
          next unless output.respond_to?(name,true)
          met = output.method(name)
          out << case met.arity
            when 1; met.call(data)
            when 2; met.call(c,data)
            when 4; met.call(c,i,@tree,data)
            else ''
          end.to_s
        rescue TagSkipError
          skip[c.close] = true if c.is_a?(OpenTag)
        rescue TagContentSkipError
          (i + 1).upto(c.close-1) { |j| skip[j] = true } if c.is_a?(OpenTag)
        end
      end
      out << output.finish_output.to_s
    end #}}}

    def prepare(output) #{{{
      @tree.each do |c|
        next unless c.is_a?(OpenTag) && output.respond_to?('mP' + c.type,true)
        begin
          output.send('mP' + c.type,c.data)
        rescue TagSkipError, TagContentSkipError
        end
      end
      output.finish_prepare
      self
    end #}}}

    private

    def grammar(name) #{{{
      self.class.const_defined?(name) ? self.class.const_get(name) : []
    end #}}}

    def gparse(text,grammar,position_in_markup=0,level=0) #{{{
      return if text.nil?
      s = StringScanner.new(text)
      # patterns without an end after a position, so that it is only searched once
      endless = Hash.new(text.bytesize+1)
      until s.eos?
        success = false
        grammar.each do |pat|
          next unless s.match?(pat.pstart)
          pos = s.pos
          bol = s.beginning_of_line?
          ts  = s.scan(pat.pstart)
          te  = if s.eos?
            '' =~ pat.pend ? '' : nil
          elsif (pat.bol && !bol) || s.pos >= endless[pat]
            nil
          else
            found = s.scan_until(pat.pend)
            # ^ also matches at the current position, so it has to be searched every time
            endless[pat] = s.pos if found.nil? && !pat.anchored
            found
          end

          # a match that consumes nothing would be repeated forever
          if te.nil? || s.pos == pos
            s.pos = pos
            next
          end

          ti = te.sub(pat.pend,'')
          te = te[ti.length..-1]
          @tree << ot = OpenTag.new(pat.type,level)
          tpos = @tree.length-1
          begin
            inner = respond_to?('m' + pat.type,true) ? send('m' + pat.type,ts,ti,te) : ti
          rescue TagError
            @tree.pop
            s.pos = pos
            next
          rescue TagSkipError
            @tree.pop
            success = true
            next
          end
          # inner can be shorter than ti, e.g. without the spaces at the start
          skipped = inner ? ti.byterindex(inner).to_i : 0
          gparse(inner,grammar('G' + pat.type),position_in_markup+pos+ts.bytesize+skipped,level+1)
          @tree << CloseTag.new(pat.type,tpos,position_in_markup+s.pos,level)
          ot.close = @tree.length-1
          success = true
          break
        end
        unless success
          @tree << +'' unless @tree.last.is_a?(String)
          @tree.last << s.getch
        end
      end
    end #}}}
  end
end
